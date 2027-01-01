/* Shared browser-tab audio & video capture driven by 2s-lookahead BeatListener phase alignment. */
(() => {
const TWO_PI = Math.PI * 2;
const wrapHalf = (value) => value - Math.round(value);
const clamp = (value, low, high) => Math.max(low, Math.min(high, value));

function melodicContour(spectrum, sampleRate, fftSize) {
  const binWidth=sampleRate/fftSize;
  let peak=-Infinity, frequency=180;
  for(let bin=Math.ceil(180/binWidth);bin<spectrum.length&&bin*binWidth<=2200;bin++){
    if(spectrum[bin]<=peak)continue;
    peak=spectrum[bin];frequency=bin*binWidth;
  }
  const strength=Math.min(1,Math.max(0,(peak+75)/35));
  return strength*(.3+.7*Math.log(frequency/180)/Math.log(2200/180));
}

const soundBar=document.getElementById('sound-bar');
const host=document.createElement('div');
host.className='tab-audio-controls';
const idleButtonText=soundBar?'Music · M':'Music source · M';
const idleStatusText=soundBar?'':'YouTube or Spotify · choose a tab and share its audio';
host.innerHTML=`<button type="button">${idleButtonText}</button> <span role="status">${idleStatusText}</span>`;
const button=host.querySelector('button'),status=host.querySelector('span');
if(soundBar){
  soundBar.append(host);
}else{
  Object.assign(host.style,{position:'fixed',top:'68px',right:'24px',zIndex:'8',maxWidth:'min(340px,85vw)',padding:'8px',background:'#111d',fontSize:'11px'});
  Object.assign(button.style,{display:'block',width:'100%',padding:'12px 18px',marginBottom:'7px',background:'#b7ff36',color:'#101010',border:'1px solid #e1ffb5',fontWeight:'700',fontSize:'14px',cursor:'pointer'});
  document.body.append(host);
}
button.title='Press M while playing to share audio and video from another browser tab';
// Sites that embed the game, such as itch.io, do not let it share a tab: offer the full version instead.
const FULL_VERSION='https://cangrejometralleta.github.io/openslaved/';
const blockedByHost=window.self!==window.top&&!document.featurePolicy?.allowsFeature('display-capture');
if(blockedByHost)status.textContent=soundBar?'Opens full version':'Opens the full version, where you can share a tab';
let stream,context,source,analyser,muted,spectrum,raf,token=0,last=0,delayNode,listener;
const syncDelay=2,analysisQueue=[],videoQueue=[];
let lastVideo=0,speakerBeat=0,hasLocked=false;
const delayedPicture=window.clubProjectionCanvas=document.createElement("canvas");delayedPicture.width=480;delayedPicture.height=270;const pictureBrush=delayedPicture.getContext("2d");
const projection=window.clubVideoElement=document.createElement('video');projection.muted=true;projection.playsInline=true;projection.autoplay=true;
const frame=window.clubAudioFrame={active:false,ready:false,videoReady:false,onset:false,bpm:null,energy:0,phase:0,pulse:0,melody:0};
let roomSound;
function ensureListener(){
  if(!listener&&typeof window.BeatListener==='function')listener=new window.BeatListener();
  return listener;
}
function release(notify=true){
  roomSound?.dispose();roomSound=null;
  token++;cancelAnimationFrame(raf);analysisQueue.length=0;videoQueue.length=0;speakerBeat=0;hasLocked=false;delayNode?.disconnect();pictureBrush.clearRect(0,0,480,270);
  if(stream)stream.getTracks().forEach(track=>track.stop());
  stream=null;projection.pause();projection.srcObject=null;source?.disconnect();analyser?.disconnect();muted?.disconnect();
  context?.close().catch(()=>{});context=null;
  Object.assign(frame,{active:false,ready:false,videoReady:false,onset:false,bpm:null,energy:0,phase:0,pulse:0,melody:0});
  listener?.reset();
  button.disabled=false;button.classList.remove('sharing');button.textContent=idleButtonText;
  if(notify)window.dispatchEvent(new CustomEvent('club-audio-source',{detail:{external:false}}));
}
function sample(){
  if(!frame.active)return;
  roomSound?.update();
  const t=context.currentTime,dt=Math.min(.1,Math.max(0,t-last));last=t;
  analyser.getFloatFrequencyData(spectrum);
  const beatTracker=ensureListener();
  beatTracker?.update(spectrum,context.sampleRate,analyser.fftSize,t);
  const melody=melodicContour(spectrum,context.sampleRate,analyser.fftSize);
  analysisQueue.push({time:t,energy:beatTracker?beatTracker.energy:0,melody});

  const due=t-syncDelay-(context.outputLatency||context.baseLatency||0);
  while(analysisQueue.length&&analysisQueue[0].time<=due){
    const ready=analysisQueue.shift();
    frame.time=ready.time;frame.energy=ready.energy;frame.melody=ready.melody;
  }

  const bpm=beatTracker?beatTracker.bpm:120;
  const step=dt*bpm/60;
  const beforeFloor=Math.floor(speakerBeat);
  if(beatTracker&&beatTracker.locked){
    // Project BeatListener's 2-second lookahead back onto the exact audio timestamp reaching the speakers.
    const targetBeat=(beatTracker.beat+beatTracker.phaseError)-(t-due)*bpm/60;
    const diff=wrapHalf(targetBeat-speakerBeat);
    if(!hasLocked){
      speakerBeat+=diff>=0?diff:diff+1;
      hasLocked=true;
    }else{
      const shift=clamp(diff*Math.min(1,dt*6),-step*.45,step*.45);
      speakerBeat+=step+shift;
    }
  }else{
    speakerBeat+=step;
  }

  const beatDist=Math.abs(speakerBeat-Math.round(speakerBeat));
  frame.bpm=hasLocked?Math.round(bpm*2)/2:null;
  frame.phase=speakerBeat*TWO_PI;
  frame.onset=hasLocked&&Math.floor(speakerBeat)>beforeFloor;
  frame.pulse=hasLocked?Math.max(0,1-beatDist*4)**2:Math.min(1,frame.energy*.8);

  if(projection.readyState>=2&&t-lastVideo>=1/15){
    lastVideo=t;const shot=document.createElement('canvas');shot.width=480;shot.height=270;
    shot.getContext('2d').drawImage(projection,0,0,480,270);videoQueue.push({time:t,shot});
  }
  let shown;while(videoQueue.length&&videoQueue[0].time<=due)shown=videoQueue.shift();
  if(shown)pictureBrush.drawImage(shown.shot,0,0);
  while(videoQueue.length>40)videoQueue.shift();
  frame.videoReady=due>=0&&frame.time!==undefined;
  frame.ready=frame.videoReady&&hasLocked;
  status.textContent=!frame.videoReady?(soundBar?'Syncing 2s…':'Synchronizing audio + video · 2 seconds'):beatTracker?.locked?(soundBar?`${Math.round(bpm)} BPM`:`Tab connected · ${Math.round(bpm)} BPM · 2s sync`):hasLocked?(soundBar?`~${Math.round(bpm)} BPM`:`Tab connected · holding ${Math.round(bpm)} BPM`):(soundBar?'Listening…':'Tab connected · finding the beat…');
  raf=requestAnimationFrame(sample);
}
async function capture(){
  if(frame.active){release();status.textContent=soundBar?'':'Internal music active';return;}
  if(!navigator.mediaDevices?.getDisplayMedia){status.textContent=soundBar?'Use Chrome/Edge':'Open in Chrome/Edge on localhost or HTTPS to share tab audio.';return;}
  const attempt=++token;button.disabled=true;status.textContent=soundBar?'Select tab + audio…':'Choose YouTube or Spotify and enable Share tab audio.';
  let incoming;
  try{
    incoming=await navigator.mediaDevices.getDisplayMedia({video:true,audio:{suppressLocalAudioPlayback:true,echoCancellation:false,noiseSuppression:false,autoGainControl:false},preferCurrentTab:false,selfBrowserSurface:'exclude',systemAudio:'exclude'});
    if(attempt!==token){incoming.getTracks().forEach(t=>t.stop());return;}
    if(!incoming.getAudioTracks().length)throw new Error('no-audio');
    stream=incoming;projection.srcObject=incoming;projection.play().catch(()=>{});context=new AudioContext();await context.resume();
    if(attempt!==token)return;
    source=context.createMediaStreamSource(new MediaStream(stream.getAudioTracks()));
    analyser=context.createAnalyser();analyser.fftSize=2048;analyser.smoothingTimeConstant=0;
    spectrum=new Float32Array(analyser.frequencyBinCount);
    ensureListener()?.reset();speakerBeat=0;hasLocked=false;
    // Analyze 2 seconds ahead; play audio and project frames with the same two-second delay.
    muted=context.createGain();muted.gain.value=0;
    source.connect(analyser);analyser.connect(muted);muted.connect(context.destination);
    delayNode=context.createDelay(2.5);delayNode.delayTime.value=syncDelay;source.connect(delayNode);roomSound=createRoomSound(context,context.destination);delayNode.connect(roomSound.input);
    stream.getTracks().forEach(track=>track.addEventListener('ended',()=>{if(frame.active){release();status.textContent=soundBar?'':'Capture ended · internal music active';}}));
    frame.active=true;frame.ready=false;frame.videoReady=false;delete frame.time;last=context.currentTime;lastVideo=-1;
    button.disabled=false;button.classList.add('sharing');button.textContent=soundBar?'Stop · M':'Stop sharing';
    window.dispatchEvent(new CustomEvent('club-audio-source',{detail:{external:true}}));
    raf=requestAnimationFrame(sample);
  }catch(error){
    incoming?.getTracks().forEach(t=>t.stop());release(false);
    status.textContent=error.message==='no-audio'?(soundBar?'Enable tab audio':'No audio received. Choose a tab and enable audio sharing.'):error.name==='NotAllowedError'?(soundBar?'':'Capture cancelled. Try again.'):(soundBar?'Share failed':'Capture failed. Choose a tab with shareable audio in Chrome/Edge.');
  }
}
function openMusicSource(){
  if(button.disabled)return;
  if(document.pointerLockElement)document.exitPointerLock();
  if(blockedByHost){window.open(FULL_VERSION,'_blank','noopener');return;}
  capture();
}
window.openClubMusicSource=openMusicSource;
window.readMelodicContour=melodicContour;
button.addEventListener('click',openMusicSource);
window.addEventListener('pagehide',()=>release(false));
})();
