(() => {
  'use strict';

  // Phones cannot share a browser tab, so they can listen to the room instead.
  // The sound is only measured here: it is never recorded, played back or sent anywhere.
  const FFT_SIZE = 2048;
  const FADE_OUT_SEC = 2; // The club music needs this long to fall silent.
  const RAW_SOUND = { echoCancellation: false, noiseSuppression: false, autoGainControl: false };

  const button = document.getElementById('mic-toggle');
  const status = document.getElementById('mic-status');
  const frame = window.clubAudioFrame;
  const listener = new window.BeatListener();

  let stream = null;
  let context = null;
  let source = null;
  let analyser = null;
  let spectrum = null;
  let raf = 0;
  let startedAt = 0;

  if (!matchMedia('(pointer: coarse)').matches) {
    return;
  }
  document.querySelector('.tab-audio-controls').hidden = true;
  if (!navigator.mediaDevices?.getUserMedia) {
    return;
  }
  button.hidden = false;
  button.addEventListener('click', () => (stream ? stopListening('') : startListening()));
  // Never keep the microphone open behind another tab or a locked screen.
  document.addEventListener('visibilitychange', () => {
    if (document.hidden && stream) {
      stopListening('Microphone off');
    }
  });
  window.addEventListener('pagehide', () => releaseMicrophone());

  function say(message) {
    if (status.textContent !== message) {
      status.textContent = message;
      status.hidden = !message;
    }
  }

  async function startListening() {
    button.disabled = true;
    say('');
    // Created inside the tap: phones keep audio suspended otherwise.
    const ownContext = new AudioContext();
    const resumed = ownContext.resume();
    try {
      const incoming = await navigator.mediaDevices.getUserMedia({ audio: RAW_SOUND });
      stream = incoming;
      context = ownContext;
      await resumed;
      if (document.hidden || !stream) {
        releaseMicrophone();
        return;
      }
      connectMicrophone();
    } catch (error) {
      if (!context) {
        ownContext.close().catch(() => {});
      }
      releaseMicrophone();
      say(explainFailure(error));
    } finally {
      button.disabled = false;
    }
  }

  function connectMicrophone() {
    source = context.createMediaStreamSource(stream);
    analyser = context.createAnalyser();
    analyser.fftSize = FFT_SIZE;
    analyser.smoothingTimeConstant = 0;
    spectrum = new Float32Array(analyser.frequencyBinCount);
    source.connect(analyser);
    stream.getTracks().forEach((track) => track.addEventListener('ended', () => stopListening('Microphone off')));

    listener.reset();
    startedAt = context.currentTime;
    Object.assign(frame, { active: true, ready: false, onset: false, bpm: listener.bpm, energy: 0, phase: 0, pulse: 0, melody: 0 });
    announceSource(true);
    button.textContent = 'Stop microphone';
    button.setAttribute('aria-pressed', 'true');
    raf = requestAnimationFrame(sampleRoom);
  }

  function sampleRoom() {
    const time = context.currentTime;
    if (time - startedAt >= FADE_OUT_SEC) {
      analyser.getFloatFrequencyData(spectrum);
      listener.update(spectrum, context.sampleRate, FFT_SIZE, time);
      Object.assign(frame, {
        ready: listener.locked,
        onset: listener.onset,
        bpm: listener.bpm,
        phase: listener.beat * Math.PI * 2,
        energy: listener.energy,
        melody: window.readMelodicContour(spectrum, context.sampleRate, FFT_SIZE),
      });
    }
    say(listener.locked ? `${Math.round(listener.bpm)} BPM` : 'Listening...');
    raf = requestAnimationFrame(sampleRoom);
  }

  function releaseMicrophone() {
    cancelAnimationFrame(raf);
    stream?.getTracks().forEach((track) => track.stop());
    source?.disconnect();
    context?.close().catch(() => {});
    stream = null;
    source = null;
    context = null;
  }

  function stopListening(message) {
    if (!stream) {
      return;
    }
    releaseMicrophone();
    Object.assign(frame, { active: false, ready: false, onset: false, bpm: null, energy: 0, phase: 0, pulse: 0, melody: 0 });
    announceSource(false);
    button.textContent = 'Use microphone';
    button.setAttribute('aria-pressed', 'false');
    say(message);
  }

  function announceSource(external) {
    window.dispatchEvent(new CustomEvent('club-audio-source', { detail: { external } }));
  }

  function explainFailure(error) {
    if (error.name === 'NotAllowedError') {
      return 'Microphone blocked. Allow it in the browser settings.';
    }
    return error.name === 'NotFoundError' ? 'No microphone found.' : 'Microphone unavailable.';
  }
})();
