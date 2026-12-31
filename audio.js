// Acoustic distance muffle shared by internal acid synthesis and tab-audio playback.
function createRoomSound(context, destination) {
  const MIN_MUFFLE_HZ = 460;
  const MAX_OPEN_HZ = 16000;
  const DISTANCE_ATTENUATION = 0.78;

  const filter = context.createBiquadFilter();
  const level = context.createGain();
  filter.type = 'lowpass';
  filter.Q.value = 0.85;
  filter.frequency.value = MAX_OPEN_HZ;
  filter.connect(level);
  level.connect(destination);

  let previous = -1;
  function update() {
    const distance = window.clubRoomDistance || 0;
    if (Math.abs(distance - previous) < 0.01) {
      return;
    }
    previous = distance;
    const cutoff = MAX_OPEN_HZ * Math.pow(MIN_MUFFLE_HZ / MAX_OPEN_HZ, distance);
    filter.frequency.setTargetAtTime(cutoff, context.currentTime, 0.22);
    level.gain.setTargetAtTime(1 - distance * DISTANCE_ATTENUATION, context.currentTime, 0.22);
  }

  update();
  return {
    input: filter,
    update,
    dispose() {
      filter.disconnect();
      level.disconnect();
    },
  };
}

// Overdriven 135 BPM F# acid-industrial synthesizer modeled on Slave of God's spectral profile.
function createScore({ player, signals, isPlaying }) {
  const TEMPO_BPM = 135;
  const BEAT_SEC = 60 / TEMPO_BPM;
  const STEP_SEC = BEAT_SEC / 4;
  const ROOT_F_SHARP_1_HZ = 46.249;
  const SILENCE = 0.0001;
  const PA_CABINET_CUTOFF_HZ = 3350;

  // Original riff in F# minor with a flat second, written for this game. Semitones from F#1 (46.25 Hz):
  // 0=F#1, 1=G1, 3=A1, 7=C#2, 8=D2, 10=E2, 12=F#2, 13=G2, 15=A2. _ is a rest.
  const _ = null;
  const ACID_PATTERNS = [
    [0, 0, 12, _, 3, 0, 12, _, 0, 15, 12, _, 1, 0, 10, 12],
    [0, _, 12, 0, 0, 15, _, 0, 12, 10, _, 0, 8, 7, 3, 1],
    [0, 12, _, 0, 3, _, 12, 15, 0, 12, _, 0, 13, 12, 10, _],
    [0, 0, 12, 0, _, 7, 8, 7, 0, _, 12, 0, 15, 13, 12, 10],
  ];

  const STAB_PHRASES = [
    [12, 15, 19, 24, 22, 19, 15, 12],
    [24, 25, 24, 19, 22, 19, 15, 13],
    [12, 19, 20, 19, 24, 22, 19, 15],
    [27, 24, 22, 19, 20, 19, 15, 12],
  ];

  // Original screaming fuzz lead in F# (semitones from F#1 = 46.25 Hz):
  // 34=E4, 36=F#4, 37=G4, 39=A4, 42=C5 (tritone), 43=C#5, 45=D#5, 46=E5, 48=F#5, 49=G5.
  const LEAD_SCALE = [34, 36, 37, 39, 42, 43, 45, 46, 48, 49];
  const LEAD_NEIGHBORS = [-2, -1, 1, 2, 3, -5];
  const LEAD_PHRASES = [
    [43, _, _, _, 42, _, 36, _, 43, _, 46, _, _, 45, 42, _],
    [48, _, _, 46, _, 43, _, _, 45, _, _, 42, _, 39, 37, _],
    [36, _, 42, _, _, 43, _, 34, _, 45, _, _, 46, _, 43, _],
    [45, _, 46, _, _, 48, _, _, 43, _, 42, _, 39, _, 36, _],
  ];
  const LEAD_ORDER = [0, 0, 1, 2, 0, 3, 1, 3]; // One phrase per bar before intermittent mutations.
  const LEAD_LEVEL = 0.54;
  const LEAD_PRE_DRIVE = 26;
  const LEAD_POST_DRIVE = 7.5;
  const LEAD_LOW_CUT_HZ = 265;
  const LEAD_THROAT_HZ = 1180;
  const LEAD_BITE_HZ = 2150;
  const LEAD_CABINET_HZ = 4650;
  const TOP_LEVEL = 0.44;
  const TOP_ECHO_FEEDBACK = 0.16; // The echo's distortion amplifies quiet sound about 4 times: at 0.25 it never dies out.

  // Loudness of each maraca stroke in a bar, strongest between the kicks.
  const MARACA_STROKES = [0.35, 0.3, 1.0, 0.45, 0.35, 0.3, 0.9, 0.6, 0.35, 0.3, 1.0, 0.45, 0.35, 0.6, 0.9, 0.55];
  const MARACA_LEVEL = 0.8;

  const toggle = document.querySelector('#sound-toggle');
  const volume = document.querySelector('#sound-volume');
  const status = document.querySelector('#sound-status');

  let context;
  let output;
  let mix;
  let topMix; // Maraca and lead: joins after the limiter, or the bass would squash them.
  let leadInput;
  let leadPreFilter;
  let leadCabinet;
  let topSend; // Feeds the spectral cloud and the echo.
  let topWet;
  let topEchoFeedback = [];
  let acidSaw;
  let acidSub;
  let subGain;
  let filterA;
  let filterB;
  let throatPeak;
  let envelope;
  let duck;
  let echo;
  let echoFeedback;
  let echoWet;
  let paCabinet;
  let noiseBuffer;
  let kickClipper;
  let roomSound;

  let running = false;
  let enabled = true;
  let nextTime = 0;
  let step = 0;
  let seenSignals = 0;
  let previousPitch = ROOT_F_SHARP_1_HZ * 2;
  let previousSlide = false;
  let resonance = 0.35;
  let externalDrive = 0.45;
  let externalTipsiness = 0.0;
  let scheduler;
  let fadeTimer;

  let phrase = ACID_PATTERNS[0].slice();
  let accents = [];
  let slides = [];
  let gritColor = 1.0;
  let swing = 0.04;
  let leadPhrase = LEAD_PHRASES[0].slice();
  let leadHolds = new Array(16).fill(2);
  let leadSlides = new Array(16).fill(false);
  let leadRubs = new Array(16).fill(0);
  let leadDetune = 1.011;
  let previousLeadPitch = 0;

  const visualNotes = [];
  let visualNote = null;

  function readVisualMusic() {
    if (!running || !context || context.state !== 'running') {
      return null;
    }
    const stamp = context.getOutputTimestamp ? context.getOutputTimestamp().contextTime : 0;
    const latency = context.outputLatency || context.baseLatency || 0;
    const time = stamp || (context.currentTime - latency);

    while (visualNotes.length && visualNotes[0].time <= time) {
      visualNote = visualNotes.shift();
    }
    const decay = visualNote ? Math.max(0, 1 - (time - visualNote.time) / (STEP_SEC * 1.6)) : 0;
    const melody = visualNote ? visualNote.height * decay : 0;
    return {
      beat: Math.max(0, (step + (time - nextTime) / STEP_SEC) / 4),
      melody,
    };
  }

  function updateMasterGain() {
    if (toggle) {
      toggle.textContent = enabled ? 'Sound: on' : 'Sound: off';
      toggle.setAttribute('aria-pressed', String(enabled));
    }
    if (output && context) {
      const target = enabled ? Number(volume ? volume.value : 0.55) * 0.68 : 0;
      output.gain.setTargetAtTime(target, context.currentTime, 0.035);
    }
  }

  function makeNoiseBuffer() {
    const buffer = context.createBuffer(1, context.sampleRate, context.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < data.length; i++) {
      data[i] = Math.random() * 2 - 1;
    }
    return buffer;
  }

  // Asymmetric diode + foldback distortion curve for screaming 303 harmonics.
  function makeAcidFuzzCurve(driveAmount) {
    const shaper = context.createWaveShaper();
    const curve = new Float32Array(4096);
    for (let i = 0; i < curve.length; i++) {
      const x = (i * 2) / (curve.length - 1) - 1;
      const biased = x * driveAmount + 0.18 * x * x;
      const folded = Math.tanh(biased) + 0.22 * Math.sin(biased * 2.6);
      curve[i] = Math.max(-0.92, Math.min(0.92, folded * 0.78));
    }
    shaper.curve = curve;
    shaper.oversample = '4x';
    return shaper;
  }

  // Heavy brickwall soft-clipper collapsing crest factor on kick + bass hits (~2.0 crest).
  function makeBrickwallCurve(driveAmount) {
    const shaper = context.createWaveShaper();
    const curve = new Float32Array(2048);
    for (let i = 0; i < curve.length; i++) {
      const x = (i * 2) / (curve.length - 1) - 1;
      const pushed = x * driveAmount + (x > 0 ? 0.12 * x * x : -0.05 * x * x);
      curve[i] = Math.tanh(pushed) * 0.88;
    }
    shaper.curve = curve;
    shaper.oversample = '2x';
    return shaper;
  }

  function buildAudioGraph() {
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) {
      throw new Error('Web Audio unavailable');
    }
    context = new AudioCtx();
    output = context.createGain();
    mix = context.createGain();
    mix.gain.value = 0;

    const busClipper = makeBrickwallCurve(2.35);
    paCabinet = context.createBiquadFilter();
    paCabinet.type = 'lowpass';
    paCabinet.frequency.value = PA_CABINET_CUTOFF_HZ;
    paCabinet.Q.value = 0.95;

    const subBoost = context.createBiquadFilter();
    subBoost.type = 'lowshelf';
    subBoost.frequency.value = 105;
    subBoost.gain.value = 5.5;

    const limiter = context.createDynamicsCompressor();
    limiter.threshold.value = -9;
    limiter.knee.value = 6;
    limiter.ratio.value = 14;
    limiter.attack.value = 0.002;
    limiter.release.value = 0.11;

    mix.connect(subBoost);
    subBoost.connect(busClipper);
    busClipper.connect(paCabinet);
    paCabinet.connect(limiter);
    limiter.connect(output);

    buildTopLayers();

    roomSound = createRoomSound(context, context.destination);
    output.connect(roomSound.input);

    noiseBuffer = makeNoiseBuffer();
    kickClipper = makeBrickwallCurve(4.6);
    const kickCabinet = context.createBiquadFilter();
    kickCabinet.type = 'lowpass';
    kickCabinet.frequency.value = 420;
    kickCabinet.Q.value = 0.8;
    kickClipper.connect(kickCabinet);
    kickCabinet.connect(mix);

    buildDualAcidVoice();
    updateMasterGain();
  }

  // Asymmetric diode + wavefold curve rich in even (2x) and odd (3x) screaming harmonics, zero at silence.
  function makeLeadFuzzCurve(driveAmount) {
    const shaper = context.createWaveShaper();
    const curve = new Float32Array(4096);
    for (let i = 0; i < curve.length; i++) {
      const x = (i * 2) / (curve.length - 1) - 1;
      const driven = x * driveAmount;
      const folded = driven >= 0
        ? Math.tanh(driven * 1.25) + 0.18 * Math.sin(Math.min(Math.PI, driven * 0.85))
        : 0.66 * Math.tanh(driven * 0.72);
      curve[i] = Math.max(-0.94, Math.min(0.94, folded * 0.88));
    }
    shaper.curve = curve;
    shaper.oversample = '4x';
    return shaper;
  }

  // Impulse made of frozen partials of the riff's notes. Convolving with it multiplies both spectra, so each
  // sound leaves behind a cloud of only the harmonics it shares with them.
  function makeSpectralCloud() {
    const seconds = 2.4;
    const rate = context.sampleRate;
    const length = Math.floor(rate * seconds);
    const buffer = context.createBuffer(2, length, rate);
    const degrees = [0, 3, 7, 10, 12];
    for (let channel = 0; channel < 2; channel++) {
      const data = buffer.getChannelData(channel);
      for (let partial = 0; partial < 30; partial++) {
        const octave = 3 + Math.floor(partial / degrees.length) * 0.5;
        const stretch = 1 + (Math.random() - 0.5) * 0.016;
        const hz = ROOT_F_SHARP_1_HZ * Math.pow(2, Math.floor(octave) + degrees[partial % degrees.length] / 12) * stretch * (octave % 1 ? 1.5 : 1);
        const turn = (2 * Math.PI * hz) / rate;
        const fade = Math.exp(-(1.9 + hz / 1800) / rate);
        const phase = Math.random() * 2 * Math.PI;
        const level = 1 / Math.sqrt(1 + partial);
        // A shrinking rotation gives the fading sine without calling Math.sin per sample.
        const turnX = Math.cos(turn) * fade;
        const turnY = Math.sin(turn) * fade;
        let x = Math.cos(phase) * level;
        let y = Math.sin(phase) * level;
        for (let i = 0; i < length; i++) {
          data[i] += y;
          const nextX = x * turnX - y * turnY;
          y = x * turnY + y * turnX;
          x = nextX;
        }
      }
      const attack = rate * 0.03;
      for (let i = 0; i < attack; i++) {
        data[i] *= i / attack;
      }
    }
    return buffer;
  }

  function buildTopLayers() {
    topMix = context.createGain();
    topMix.gain.value = 0;
    const topLimiter = context.createDynamicsCompressor();
    topLimiter.threshold.value = -12;
    topLimiter.ratio.value = 8;
    topLimiter.attack.value = 0.003;
    topLimiter.release.value = 0.09;
    const topTrim = context.createGain();
    topTrim.gain.value = TOP_LEVEL;
    topMix.connect(topLimiter);
    topLimiter.connect(topTrim);
    topTrim.connect(output);

    topSend = context.createGain();
    topWet = context.createGain();
    topWet.connect(topMix);

    // Lead: resonant throat drive into dual asymmetric diode fuzz, mid formants (1.18 & 2.15 kHz), and 4.65 kHz cabinet.
    leadInput = context.createGain();
    leadPreFilter = context.createBiquadFilter();
    leadPreFilter.type = 'peaking';
    leadPreFilter.frequency.value = LEAD_THROAT_HZ;
    leadPreFilter.Q.value = 2.1;
    leadPreFilter.gain.value = 6.5;

    const firstFuzz = makeLeadFuzzCurve(LEAD_PRE_DRIVE);
    const cleanLow = context.createBiquadFilter();
    cleanLow.type = 'highpass';
    cleanLow.frequency.value = LEAD_LOW_CUT_HZ;
    cleanLow.Q.value = 0.8;

    const secondFuzz = makeLeadFuzzCurve(LEAD_POST_DRIVE);
    const throatFormant = context.createBiquadFilter();
    throatFormant.type = 'peaking';
    throatFormant.frequency.value = LEAD_THROAT_HZ;
    throatFormant.Q.value = 1.55;
    throatFormant.gain.value = 7.5;

    const biteFormant = context.createBiquadFilter();
    biteFormant.type = 'peaking';
    biteFormant.frequency.value = LEAD_BITE_HZ;
    biteFormant.Q.value = 1.35;
    biteFormant.gain.value = 4.5;

    leadCabinet = context.createBiquadFilter();
    leadCabinet.type = 'lowpass';
    leadCabinet.frequency.value = LEAD_CABINET_HZ;
    leadCabinet.Q.value = 0.9;

    const leadDry = context.createGain();
    leadDry.gain.value = 0.48;

    leadInput.connect(leadPreFilter);
    leadPreFilter.connect(firstFuzz);
    firstFuzz.connect(cleanLow);
    cleanLow.connect(secondFuzz);
    secondFuzz.connect(throatFormant);
    throatFormant.connect(biteFormant);
    biteFormant.connect(leadCabinet);
    leadCabinet.connect(leadDry);
    leadDry.connect(topMix);
    leadDry.connect(topSend);

    const cloud = context.createConvolver();
    cloud.buffer = makeSpectralCloud();
    const cloudFuzz = makeAcidFuzzCurve(9);
    const cloudLevel = context.createGain();
    cloudLevel.gain.value = 0.42;
    topSend.connect(cloud);
    cloud.connect(cloudFuzz);
    cloudFuzz.connect(cloudLevel);
    cloudLevel.connect(topWet);

    // Ping-pong echo on dotted eighths. Each repeat is distorted again and loses some treble.
    const merger = context.createChannelMerger(2);
    const sides = [0, 1].map((channel) => {
      const delay = context.createDelay(1.0);
      delay.delayTime.value = STEP_SEC * 3;
      const dirt = makeAcidFuzzCurve(3.2);
      const tone = context.createBiquadFilter();
      tone.type = 'bandpass';
      tone.frequency.value = channel ? 1900 : 1400;
      tone.Q.value = 0.6;
      const feedback = context.createGain();
      feedback.gain.value = TOP_ECHO_FEEDBACK;
      delay.connect(dirt);
      dirt.connect(tone);
      tone.connect(feedback);
      tone.connect(merger, 0, channel);
      return { delay, feedback };
    });
    sides[0].feedback.connect(sides[1].delay);
    sides[1].feedback.connect(sides[0].delay);
    topEchoFeedback = sides.map((side) => side.feedback);
    const mono = context.createGain();
    mono.channelCount = 1;
    mono.channelCountMode = 'explicit';
    topSend.connect(mono);
    mono.connect(sides[0].delay);
    const echoLevel = context.createGain();
    echoLevel.gain.value = 0.55;
    merger.connect(echoLevel);
    echoLevel.connect(topWet);
  }

  function buildDualAcidVoice() {
    acidSaw = context.createOscillator();
    acidSaw.type = 'sawtooth';
    acidSaw.frequency.value = ROOT_F_SHARP_1_HZ * 2;

    acidSub = context.createOscillator();
    acidSub.type = 'square';
    acidSub.frequency.value = ROOT_F_SHARP_1_HZ;
    subGain = context.createGain();
    subGain.gain.value = 0.46;

    filterA = context.createBiquadFilter();
    filterA.type = 'lowpass';
    filterA.Q.value = 15.5;

    filterB = context.createBiquadFilter();
    filterB.type = 'lowpass';
    filterB.Q.value = 8.5;

    throatPeak = context.createBiquadFilter();
    throatPeak.type = 'peaking';
    throatPeak.frequency.value = 1150;
    throatPeak.Q.value = 3.2;
    throatPeak.gain.value = 7.5;

    const acidFuzz = makeAcidFuzzCurve(11.5);
    envelope = context.createGain();
    envelope.gain.value = SILENCE;
    duck = context.createGain();

    acidSaw.connect(filterA);
    acidSub.connect(subGain);
    subGain.connect(filterA);

    filterA.connect(filterB);
    filterB.connect(throatPeak);
    throatPeak.connect(acidFuzz);
    acidFuzz.connect(envelope);
    envelope.connect(duck);
    duck.connect(mix);

    echo = context.createDelay(1.0);
    echo.delayTime.value = STEP_SEC * 3;
    echoFeedback = context.createGain();
    const echoFilter = context.createBiquadFilter();
    echoWet = context.createGain();
    echoFeedback.gain.value = 0.32;
    echoFilter.type = 'bandpass';
    echoFilter.frequency.value = 1080;
    echoFilter.Q.value = 1.4;
    echoWet.gain.value = 0.24;

    envelope.connect(echo);
    echo.connect(echoFilter);
    echoFilter.connect(echoFeedback);
    echoFeedback.connect(echo);
    echoFilter.connect(echoWet);
    echoWet.connect(duck);

    acidSaw.start();
    acidSub.start();
  }

  function playOverdrivenKick(time, heavyAccent) {
    const body = context.createOscillator();
    const bodyGain = context.createGain();
    body.type = 'triangle';
    body.frequency.setValueAtTime(heavyAccent ? 185 : 162, time);
    body.frequency.exponentialRampToValueAtTime(56, time + 0.065);
    body.frequency.exponentialRampToValueAtTime(46.25, time + 0.29);

    bodyGain.gain.setValueAtTime(SILENCE, time);
    bodyGain.gain.linearRampToValueAtTime(heavyAccent ? 1.35 : 1.15, time + 0.003);
    bodyGain.gain.exponentialRampToValueAtTime(0.45, time + 0.14);
    bodyGain.gain.exponentialRampToValueAtTime(SILENCE, time + 0.38);

    body.connect(bodyGain);
    bodyGain.connect(kickClipper);
    body.start(time);
    body.stop(time + 0.40);
    body.onended = () => {
      body.disconnect();
      bodyGain.disconnect();
    };

    // Industrial transient punch at 180-900 Hz.
    playIndustrialCrunch(time, 0.045, 0.26, 620, 0, false);

    duck.gain.cancelScheduledValues(time);
    duck.gain.setValueAtTime(0.24, time);
    duck.gain.exponentialRampToValueAtTime(1.0, time + BEAT_SEC * 0.72);
    topWet.gain.cancelScheduledValues(time);
    topWet.gain.setValueAtTime(0.35, time);
    topWet.gain.exponentialRampToValueAtTime(1.0, time + BEAT_SEC * 0.6);
  }

  function playIndustrialCrunch(time, duration, level, frequency, pan, grittyClap) {
    const source = context.createBufferSource();
    const band = context.createBiquadFilter();
    const crunch = makeBrickwallCurve(3.4);
    const gain = context.createGain();
    const stereo = context.createStereoPanner();

    source.buffer = noiseBuffer;
    band.type = 'bandpass';
    band.frequency.value = frequency;
    band.Q.value = grittyClap ? 1.2 : 1.8;
    stereo.pan.value = pan;

    gain.gain.setValueAtTime(SILENCE, time);
    gain.gain.linearRampToValueAtTime(level, time + 0.002);
    if (grittyClap) {
      for (let hit = 1; hit <= 3; hit++) {
        gain.gain.exponentialRampToValueAtTime(level * 0.18, time + hit * 0.011 - 0.003);
        gain.gain.linearRampToValueAtTime(level * 0.92, time + hit * 0.011);
      }
    }
    gain.gain.exponentialRampToValueAtTime(SILENCE, time + duration);

    source.connect(band);
    band.connect(crunch);
    crunch.connect(gain);
    gain.connect(stereo);
    stereo.connect(mix);

    source.start(time, Math.random() * 0.45);
    source.stop(time + duration + 0.015);
    source.onended = () => {
      source.disconnect();
      band.disconnect();
      crunch.disconnect();
      gain.disconnect();
      stereo.disconnect();
    };
  }

  function playAcidStep(time, note, accent, slide, energy) {
    if (note === null) {
      envelope.gain.setTargetAtTime(SILENCE, time, 0.016);
      previousSlide = false;
      return;
    }

    const wobble = 1 + Math.sin(step * 0.37) * externalTipsiness * 0.022;
    const pitch = ROOT_F_SHARP_1_HZ * Math.pow(2, note / 12) * wobble;
    const duration = slide ? STEP_SEC * 0.98 : STEP_SEC * 0.84;
    const lfo = 0.5 + 0.5 * Math.sin((step * Math.PI) / 96);

    // Sweeps through the measured 700-1760 Hz acid band, spiking up to 3400 Hz on accented screams.
    const baseCutoff = 660 + lfo * 960 + energy * 920 + (accent ? 1150 : 0);
    const peakCutoff = Math.min(3450, baseCutoff * gritColor);
    const floorCutoff = 165 + energy * 190;

    filterA.Q.setValueAtTime((accent ? 19.5 : 13.5 + gritColor * 2.5) + externalTipsiness * 3.0, time);
    filterB.Q.setValueAtTime(accent ? 11.0 : 7.0, time);
    throatPeak.frequency.setValueAtTime(Math.min(2200, 820 + lfo * 780 + (accent ? 450 : 0)), time);

    const glideTime = (previousSlide ? 0.058 : 0.004) + externalTipsiness * 0.042;
    const startPitch = previousSlide ? previousPitch : pitch;
    acidSaw.frequency.setValueAtTime(startPitch, time);
    acidSaw.frequency.exponentialRampToValueAtTime(pitch, time + glideTime);
    acidSub.frequency.setValueAtTime(startPitch * 0.5, time);
    acidSub.frequency.exponentialRampToValueAtTime(pitch * 0.5, time + glideTime);

    filterA.frequency.setValueAtTime(peakCutoff, time);
    filterA.frequency.exponentialRampToValueAtTime(floorCutoff, time + duration);
    filterB.frequency.setValueAtTime(Math.min(3100, peakCutoff * 0.88), time);
    filterB.frequency.exponentialRampToValueAtTime(floorCutoff * 1.15, time + duration);

    if (!previousSlide) {
      envelope.gain.setValueAtTime(SILENCE, time);
    }
    envelope.gain.linearRampToValueAtTime(accent ? 0.74 : 0.50, time + 0.004);
    envelope.gain.exponentialRampToValueAtTime(slide ? 0.24 : SILENCE, time + duration);

    previousPitch = pitch;
    previousSlide = slide;
  }

  function playDistortedStab(time, note, pan) {
    const oscA = context.createOscillator();
    const oscB = context.createOscillator();
    const band = context.createBiquadFilter();
    const fuzz = makeAcidFuzzCurve(7.5);
    const gain = context.createGain();
    const stereo = context.createStereoPanner();

    const hz = ROOT_F_SHARP_1_HZ * 2 * Math.pow(2, note / 12);
    oscA.type = 'sawtooth';
    oscB.type = 'sawtooth';
    oscA.frequency.setValueAtTime(hz * 0.992, time);
    oscB.frequency.setValueAtTime(hz * 1.009, time);

    band.type = 'bandpass';
    band.frequency.setValueAtTime(Math.min(2800, 1150 * gritColor), time);
    band.frequency.exponentialRampToValueAtTime(480, time + STEP_SEC * 2.4);
    band.Q.value = 6.5;
    stereo.pan.value = pan;

    gain.gain.setValueAtTime(SILENCE, time);
    gain.gain.linearRampToValueAtTime(0.14, time + 0.006);
    gain.gain.exponentialRampToValueAtTime(SILENCE, time + STEP_SEC * 2.8);

    oscA.connect(band);
    oscB.connect(band);
    band.connect(fuzz);
    fuzz.connect(gain);
    gain.connect(stereo);
    stereo.connect(mix);
    gain.connect(echo);

    oscA.start(time);
    oscB.start(time);
    oscA.stop(time + STEP_SEC * 3.0);
    oscB.stop(time + STEP_SEC * 3.0);
    oscA.onended = () => {
      oscA.disconnect();
      oscB.disconnect();
      band.disconnect();
      fuzz.disconnect();
      gain.disconnect();
      stereo.disconnect();
    };
  }

  function playMaraca(time, strength, forward) {
    const source = context.createBufferSource();
    const band = context.createBiquadFilter();
    const gain = context.createGain();
    const stereo = context.createStereoPanner();
    const length = forward ? 0.075 : 0.05;

    source.buffer = noiseBuffer;
    band.type = 'bandpass';
    band.frequency.value = forward ? 5200 : 6600; // The two directions of the shake sound different.
    band.Q.value = 1.1;
    stereo.pan.value = forward ? 0.18 : 0.3;

    // The beads take a moment to land, unlike a drum hit.
    gain.gain.setValueAtTime(SILENCE, time);
    gain.gain.linearRampToValueAtTime(strength * MARACA_LEVEL, time + 0.012);
    gain.gain.exponentialRampToValueAtTime(SILENCE, time + length);

    source.connect(band);
    band.connect(gain);
    gain.connect(stereo);
    stereo.connect(topMix);
    if (strength > 0.8) {
      stereo.connect(topSend);
    }
    source.start(time, Math.random() * 0.8);
    source.stop(time + length + 0.01);
    source.onended = () => {
      source.disconnect();
      band.disconnect();
      gain.disconnect();
      stereo.disconnect();
    };
  }

  function playLead(time, note, holdSteps, slide, rubOffset) {
    const body = context.createOscillator();
    const edge = context.createOscillator();
    const edgeGain = context.createGain();
    const vibrato = context.createOscillator();
    const vibratoGain = context.createGain();
    const tone = context.createBiquadFilter();
    const gain = context.createGain();
    const extraNodes = [];

    const drift = 1 + Math.sin(step * 0.37) * externalTipsiness * 0.022;
    const hz = ROOT_F_SHARP_1_HZ * Math.pow(2, note / 12) * drift;
    const startHz = slide && previousLeadPitch > 0 ? previousLeadPitch : hz * 0.986;
    const glideSec = (slide && previousLeadPitch > 0 ? 0.045 : 0.016) + externalTipsiness * 0.028;
    const sustainSec = STEP_SEC * Math.max(0.85, holdSteps * 0.92);
    const releaseSec = sustainSec + STEP_SEC * 0.46;

    body.type = 'sawtooth';
    edge.type = 'sawtooth';
    body.frequency.setValueAtTime(startHz, time);
    body.frequency.exponentialRampToValueAtTime(hz, time + glideSec);
    edge.frequency.setValueAtTime(startHz * leadDetune, time);
    edge.frequency.exponentialRampToValueAtTime(hz * leadDetune, time + glideSec);
    edgeGain.gain.value = 0.62;

    vibrato.type = 'sine';
    vibrato.frequency.value = 5.4 + (step % 3) * 0.45;
    vibratoGain.gain.setValueAtTime(0.0, time);
    vibratoGain.gain.linearRampToValueAtTime(holdSteps >= 3 ? hz * 0.011 : hz * 0.004, time + sustainSec * 0.65);
    vibrato.connect(vibratoGain);
    vibratoGain.connect(body.frequency);
    vibratoGain.connect(edge.frequency);

    if (rubOffset !== 0) {
      const rub = context.createOscillator();
      const rubGain = context.createGain();
      rub.type = 'sawtooth';
      rub.frequency.setValueAtTime(hz * Math.pow(2, rubOffset / 12), time);
      rubGain.gain.value = rubOffset === 1 ? 0.16 : 0.20;
      rub.connect(rubGain);
      rubGain.connect(tone);
      rub.start(time);
      rub.stop(time + releaseSec + 0.02);
      extraNodes.push(rub, rubGain);
    }

    tone.type = 'lowpass';
    tone.Q.value = 3.6;
    tone.frequency.setValueAtTime(2900 + externalDrive * 1500, time);
    tone.frequency.exponentialRampToValueAtTime(1450 + externalDrive * 550, time + releaseSec);

    gain.gain.setValueAtTime(SILENCE, time);
    gain.gain.linearRampToValueAtTime(LEAD_LEVEL, time + 0.006);
    gain.gain.setValueAtTime(LEAD_LEVEL * 0.88, time + sustainSec);
    gain.gain.exponentialRampToValueAtTime(SILENCE, time + releaseSec);

    body.connect(tone);
    edge.connect(edgeGain);
    edgeGain.connect(tone);
    tone.connect(gain);
    gain.connect(leadInput);
    for (const osc of [body, edge, vibrato]) {
      osc.start(time);
      osc.stop(time + releaseSec + 0.02);
    }
    previousLeadPitch = hz;
    body.onended = () => {
      body.disconnect();
      edge.disconnect();
      edgeGain.disconnect();
      vibrato.disconnect();
      vibratoGain.disconnect();
      tone.disconnect();
      gain.disconnect();
      extraNodes.forEach((node) => node.disconnect());
    };
  }

  function readClubEnergy() {
    const validSignals = Array.isArray(signals) ? signals : [];
    const collected = validSignals.filter((s) => s.got).length;
    const remaining = validSignals.filter((s) => !s.got);
    const nearest = remaining.length
      ? Math.min(...remaining.map((s) => Math.hypot(s.x - player.x, s.z - player.z)))
      : 10;
    const proximity = Math.max(0, 1 - nearest / 10);
    const roomPresence = 1 - Math.min(1, window.clubRoomDistance || 0);
    const level = Math.min(1, 0.36 + roomPresence * 0.32 + externalDrive * 0.25 + collected * 0.14 + proximity * 0.15 + resonance * 0.32);
    return { collected, level };
  }

  function mutateAcidPhrase() {
    const base = ACID_PATTERNS[Math.floor(Math.random() * ACID_PATTERNS.length)];
    phrase = base.map((note, idx) => {
      if (idx === 0 || idx === 2 || idx === 8) {
        return note;
      }
      const roll = Math.random();
      if (roll < 0.07) {
        return null;
      }
      if (roll < 0.22) {
        return [0, 1, 3, 7, 10, 12, 15][Math.floor(Math.random() * 7)];
      }
      return note;
    });
    accents = phrase.map((note, idx) => idx % 8 === 2 || idx === 0 || idx === 9 || idx === 12 || Math.random() < 0.34);
    slides = phrase.map((_, idx) => idx === 1 || idx === 7 || idx === 13 || Math.random() < 0.36);
    gritColor = 0.86 + Math.random() * 0.52;
    swing = 0.02 + Math.random() * 0.06;
  }

  function shiftLeadDegree(note) {
    const idx = LEAD_SCALE.indexOf(note);
    if (idx < 0) {
      return LEAD_SCALE[Math.floor(Math.random() * LEAD_SCALE.length)];
    }
    const offset = LEAD_NEIGHBORS[Math.floor(Math.random() * LEAD_NEIGHBORS.length)];
    const nextIdx = Math.max(0, Math.min(LEAD_SCALE.length - 1, idx + offset));
    return LEAD_SCALE[nextIdx];
  }

  // Keeps the main hook recognizable, while intermittently mutating notes, syncopation, and fuzz bite.
  function mutateLeadPhrase(bar, time) {
    const wild = bar > 1 && (bar % 4 === 3 || Math.random() < 0.36);
    const slot = wild && Math.random() < 0.45
      ? Math.floor(Math.random() * LEAD_PHRASES.length)
      : LEAD_ORDER[bar % LEAD_ORDER.length];
    const next = LEAD_PHRASES[slot].slice();

    if (wild) {
      for (let i = 0; i < 16; i++) {
        if (next[i] !== null && Math.random() < 0.42) {
          next[i] = Math.random() < 0.14 ? null : shiftLeadDegree(next[i]);
        } else if (next[i] === null && i % 2 === 1 && next[i - 1] !== null && Math.random() < 0.18) {
          next[i] = shiftLeadDegree(next[i - 1]);
        }
      }
    }

    leadPhrase = next;
    for (let i = 0; i < 16; i++) {
      if (leadPhrase[i] === null) {
        leadHolds[i] = 0;
        leadSlides[i] = false;
        leadRubs[i] = 0;
        continue;
      }
      let span = 1;
      while (i + span < 16 && leadPhrase[i + span] === null && span < 5) {
        span++;
      }
      leadHolds[i] = wild && span > 2 && Math.random() < 0.25 ? span - 1 : span;
      leadSlides[i] = i > 0 && Math.random() < (wild ? 0.58 : 0.38);
      const rubRoll = Math.random();
      leadRubs[i] = span >= 3 && rubRoll < (wild ? 0.32 : 0.14) ? (rubRoll < 0.18 ? 1 : 7) : 0;
    }

    leadDetune = 1.008 + Math.random() * 0.008;
    if (leadPreFilter && context) {
      const throatHz = LEAD_THROAT_HZ * (0.86 + Math.random() * 0.38);
      leadPreFilter.frequency.setTargetAtTime(throatHz, time, 0.09);
    }
  }

  function arrangeStep(time) {
    const position = step % 16;
    const bar = Math.floor(step / 16);
    const state = readClubEnergy();
    const breakdown = bar % 16 === 15 && position < 8;

    if (position === 0 && bar % 4 === 0) {
      mutateAcidPhrase();
    }
    if (position === 0) {
      mutateLeadPhrase(bar, time);
    }
    const noteTime = time + (position % 2 ? STEP_SEC * swing : 0);

    if (state.collected > seenSignals) {
      [12, 15, 24].forEach((n, idx) => playDistortedStab(time + idx * STEP_SEC, n, idx * 0.5 - 0.5));
      seenSignals = state.collected;
      resonance = 1.0;
    }

    if (!breakdown && position % 4 === 0) {
      playOverdrivenKick(time, position % 8 === 0);
    }
    if (!breakdown && bar % 4 === 3 && position === 14) {
      playOverdrivenKick(noteTime, false);
    }
    if (position === 4 || position === 12) {
      playIndustrialCrunch(time, 0.14, 0.24, 1150, 0, true);
    }
    if (position % 4 === 2) {
      playIndustrialCrunch(time, 0.11, 0.13, 2150, 0.22, false);
    }
    if (position % 2 === 1 && Math.random() < 0.45) {
      playIndustrialCrunch(noteTime, 0.04, 0.075, 2450, -0.22, false);
    }

    playMaraca(noteTime, MARACA_STROKES[position], position % 2 === 0);

    // The lead enters after one bar and rests for two in every sixteen.
    const leadRests = step < 16 || bar % 16 === 12 || bar % 16 === 13;
    const leadNote = leadPhrase[position];
    if (!leadRests && leadNote !== null) {
      playLead(noteTime, leadNote, leadHolds[position], leadSlides[position], leadRubs[position]);
    }

    const note = phrase[position];
    playAcidStep(noteTime, note, accents[position], slides[position], state.level);
    visualNotes.push({
      time: noteTime,
      height: note === null ? 0 : Math.min(1, (0.28 + note / 26) * (accents[position] ? 1.15 : 0.82)),
    });

    if (bar % 4 >= 2 && position % 4 === 2) {
      const stabPhrase = STAB_PHRASES[Math.floor(bar / 2) % STAB_PHRASES.length];
      playDistortedStab(time, stabPhrase[Math.floor(position / 2)], Math.sin(position) * 0.35);
    }
    resonance *= 0.92;
  }

  function scheduleScore() {
    if (!running || !context || context.state !== 'running') {
      return;
    }
    roomSound.update();
    if (nextTime < context.currentTime - 0.1) {
      nextTime = context.currentTime + 0.03;
    }
    while (nextTime < context.currentTime + 0.12) {
      arrangeStep(nextTime);
      nextTime += STEP_SEC;
      step++;
    }
  }

  async function startScore() {
    try {
      if (!context) {
        buildAudioGraph();
      }
      clearTimeout(fadeTimer);
      await context.resume();
      if (!isPlaying()) {
        return;
      }
      mutateAcidPhrase();
      step = 0;
      previousSlide = false;
      previousLeadPitch = 0;
      seenSignals = 0;
      resonance = 0.45;
      running = true;
      nextTime = context.currentTime + 0.045;
      visualNotes.length = 0;
      visualNote = null;

      for (const bus of [mix, topMix]) {
        bus.gain.cancelScheduledValues(context.currentTime);
        bus.gain.setTargetAtTime(1.0, context.currentTime, 0.06);
      }
      clearInterval(scheduler);
      scheduler = setInterval(scheduleScore, 25);
      scheduleScore();
      if (status) {
        status.textContent = 'distorted acid · 135 bpm';
      }
    } catch (error) {
      if (status) {
        status.textContent = 'audio unavailable';
      }
    }
  }

  function stopScore(win) {
    if (!context) {
      return;
    }
    running = false;
    clearInterval(scheduler);
    const now = context.currentTime;
    if (win) {
      [12, 15, 19, 24].forEach((n, idx) => playDistortedStab(now + idx * 0.11, n, 0));
    }
    for (const bus of [mix, topMix]) {
      bus.gain.cancelScheduledValues(now);
      bus.gain.setTargetAtTime(0, now + 0.25, 0.35);
    }
    fadeTimer = setTimeout(() => {
      if (!running) {
        context.suspend().catch(() => {});
      }
    }, 1800);
    if (status) {
      status.textContent = 'the room resonates';
    }
  }

  function resonateScore() {
    if (!running || !context || context.state !== 'running') {
      return;
    }
    resonance = 1.0;
    const pan = Math.max(-1, Math.min(1, (player.x || 0) / 3.25));
    playDistortedStab(Math.max(context.currentTime + 0.015, nextTime), 12, pan);
  }

  function setDynamicState(energy, tipsiness) {
    externalDrive = Math.max(0, Math.min(1, Number(energy) || 0));
    externalTipsiness = Math.max(0, Math.min(1, Number(tipsiness) || 0));
    if (!context || !paCabinet || !echoFeedback || !echoWet) {
      return;
    }
    const now = context.currentTime;
    const cabinetHz = PA_CABINET_CUTOFF_HZ - externalTipsiness * 1100;
    paCabinet.frequency.setTargetAtTime(cabinetHz, now, 0.18);
    if (leadCabinet) {
      const leadCabHz = LEAD_CABINET_HZ + externalDrive * 1250 - externalTipsiness * 1100;
      leadCabinet.frequency.setTargetAtTime(Math.max(2400, leadCabHz), now, 0.18);
    }
    echoFeedback.gain.setTargetAtTime(0.30 + externalTipsiness * 0.22, now, 0.18);
    echoWet.gain.setTargetAtTime(0.22 + externalTipsiness * 0.24, now, 0.18);
    for (const feedback of topEchoFeedback) {
      feedback.gain.setTargetAtTime(TOP_ECHO_FEEDBACK + externalTipsiness * 0.045, now, 0.18);
    }
  }

  if (toggle) {
    toggle.addEventListener('click', () => {
      enabled = !enabled;
      updateMasterGain();
      if (running && context && context.state !== 'running') {
        context.resume().catch(() => {});
      }
    });
  }
  if (volume) {
    volume.addEventListener('input', updateMasterGain);
  }
  for (const control of [toggle, volume]) {
    if (!control) {
      continue;
    }
    control.addEventListener('keydown', (event) => event.stopPropagation());
    control.addEventListener('keyup', (event) => event.stopPropagation());
  }

  document.addEventListener('visibilitychange', () => {
    if (!context) {
      return;
    }
    if (document.hidden) {
      context.suspend().catch(() => {});
    } else if (running) {
      context.resume().catch(() => {
        if (status) {
          status.textContent = 'click sound to resume';
        }
      });
    }
  });

  return {
    start: startScore,
    stop: stopScore,
    resonate: resonateScore,
    readVisualMusic,
    setDynamicState,
  };
}
