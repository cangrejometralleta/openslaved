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

  // Semitone offsets from F#1 (46.25 Hz): 0=F#1, 4=A#1, 7=C#2, 10=E2, 12=F#2, 14=G#2, 16=A#2, 24=F#3.
  const ACID_PATTERNS = [
    [12, 7, 0, 12, 14, 4, 10, 0, 12, 7, 10, 24, 12, 4, 7, 10],
    [12, 12, 7, 0, 12, 16, 14, 4, 10, 7, 0, 12, 24, 14, 10, 7],
    [0, 12, 7, 12, 4, 14, 10, 0, 12, 12, 7, 10, 24, 16, 12, 4],
    [12, 4, 12, 7, 0, 10, 12, 14, 12, 7, 4, 10, 12, 24, 14, 10],
  ];

  const STAB_PHRASES = [
    [12, 14, 16, 24, 16, 14, 10, 7],
    [12, 19, 22, 24, 22, 16, 14, 10],
    [7, 12, 16, 24, 26, 24, 14, 10],
    [24, 16, 14, 12, 10, 7, 4, 10],
  ];

  const toggle = document.querySelector('#sound-toggle');
  const volume = document.querySelector('#sound-volume');
  const status = document.querySelector('#sound-status');

  let context;
  let output;
  let mix;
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
      if (idx === 0 || idx === 1 || idx === 6 || idx === 9) {
        return note;
      }
      const roll = Math.random();
      if (roll < 0.07) {
        return null;
      }
      if (roll < 0.22) {
        return [0, 4, 7, 10, 12, 14, 24][Math.floor(Math.random() * 7)];
      }
      return note;
    });
    accents = phrase.map((note, idx) => idx % 4 === 1 || idx === 0 || idx === 11 || Math.random() < 0.34);
    slides = phrase.map((_, idx) => idx === 3 || idx === 5 || idx === 10 || Math.random() < 0.36);
    gritColor = 0.86 + Math.random() * 0.52;
    swing = 0.02 + Math.random() * 0.06;
  }

  function arrangeStep(time) {
    const position = step % 16;
    const bar = Math.floor(step / 16);
    const state = readClubEnergy();
    const breakdown = bar % 16 === 15 && position < 8;

    if (position === 0 && bar % 4 === 0) {
      mutateAcidPhrase();
    }
    const noteTime = time + (position % 2 ? STEP_SEC * swing : 0);

    if (state.collected > seenSignals) {
      [12, 16, 24].forEach((n, idx) => playDistortedStab(time + idx * STEP_SEC, n, idx * 0.5 - 0.5));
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
      seenSignals = 0;
      resonance = 0.45;
      running = true;
      nextTime = context.currentTime + 0.045;
      visualNotes.length = 0;
      visualNote = null;

      mix.gain.cancelScheduledValues(context.currentTime);
      mix.gain.setTargetAtTime(1.0, context.currentTime, 0.06);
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
      [12, 16, 19, 24].forEach((n, idx) => playDistortedStab(now + idx * 0.11, n, 0));
    }
    mix.gain.cancelScheduledValues(now);
    mix.gain.setTargetAtTime(0, now + 0.25, 0.35);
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
    echoFeedback.gain.setTargetAtTime(0.30 + externalTipsiness * 0.22, now, 0.18);
    echoWet.gain.setTargetAtTime(0.22 + externalTipsiness * 0.24, now, 0.18);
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
