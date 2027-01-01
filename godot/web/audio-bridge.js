(() => {
  'use strict';

  // Browser audio + clock-locked HD tab-video adapter for Godot Web.
  const DEFAULT_BPM = 135;
  const EXTERNAL_FALLBACK_BPM = 120;
  const TWO_PI = Math.PI * 2;
  const VIDEO_WIDTH = 768;
  const VIDEO_HEIGHT = 432;
  const VIDEO_INTERVAL_MS = 42;
  const FALLBACK_DELAY_SEC = 2.05;
  const PIPELINE_LEAD_MS = 32;
  const MAX_QUEUE_FRAMES = 80;
  const JPEG_QUALITY = 0.86;
  const JPEG_PREFIX_LEN = 'data:image/jpeg;base64,'.length;

  let playing = false;
  let score = null;
  let contextZeroMs = 0;
  let captureRaf = 0;
  let lastCaptureMs = 0;
  let lastDeliveredJpeg = '';
  const jpegQueue = [];

  const captureCanvas = document.createElement('canvas');
  captureCanvas.width = VIDEO_WIDTH;
  captureCanvas.height = VIDEO_HEIGHT;
  const captureBrush = captureCanvas.getContext('2d', { alpha: false });
  captureBrush.imageSmoothingEnabled = true;
  captureBrush.imageSmoothingQuality = 'high';

  function ensureScore() {
    if (score || typeof window.createScore !== 'function') {
      return score;
    }
    score = window.createScore({
      player: { x: 0, z: 0 },
      signals: [],
      isPlaying: () => playing,
    });
    return score;
  }

  // Browsers keep audio suspended until the page gets a click or key press.
  function runAfterFirstGesture(action) {
    const activation = navigator.userActivation;
    if (!activation || activation.hasBeenActive) {
      action();
      return;
    }
    const gestures = ['pointerdown', 'pointerup', 'keydown'];
    const onGesture = () => {
      if (!activation.hasBeenActive) {
        return;
      }
      gestures.forEach((name) => window.removeEventListener(name, onGesture, true));
      action();
    };
    gestures.forEach((name) => window.addEventListener(name, onGesture, true));
  }

  function readExternalFrame(external) {
    return {
      externalActive: true,
      ready: Boolean(external.ready),
      onset: Boolean(external.onset),
      bpm: external.bpm || EXTERNAL_FALLBACK_BPM,
      beat: (external.phase || 0) / TWO_PI,
      energy: external.energy || 0,
      pulse: external.pulse || 0,
      melody: external.melody || 0,
    };
  }

  function readInternalFrame() {
    const activeScore = ensureScore();
    const visual = activeScore && playing ? activeScore.readVisualMusic() : null;
    return {
      externalActive: false,
      ready: true,
      onset: false,
      bpm: DEFAULT_BPM,
      beat: visual ? visual.beat : 0,
      energy: 0,
      pulse: 0,
      melody: visual ? visual.melody : 0,
    };
  }

  function hasLiveVideoTrack() {
    const el = window.clubVideoElement;
    const tracks = el && el.srcObject && el.srcObject.getVideoTracks ? el.srcObject.getVideoTracks() : [];
    return tracks.length > 0 && el.readyState >= 2;
  }

  function resetVideoSync() {
    if (captureRaf) {
      cancelAnimationFrame(captureRaf);
      captureRaf = 0;
    }
    jpegQueue.length = 0;
    contextZeroMs = 0;
    lastCaptureMs = 0;
    lastDeliveredJpeg = '';
  }

  function sampleVideoLoop() {
    const external = window.clubAudioFrame;
    if (!external || !external.active) {
      resetVideoSync();
      return;
    }

    const now = performance.now();
    if (hasLiveVideoTrack() && now - lastCaptureMs >= VIDEO_INTERVAL_MS) {
      lastCaptureMs = now;
      captureBrush.drawImage(window.clubVideoElement, 0, 0, VIDEO_WIDTH, VIDEO_HEIGHT);
      const encoded = captureCanvas.toDataURL('image/jpeg', JPEG_QUALITY).slice(JPEG_PREFIX_LEN);
      jpegQueue.push({ timeMs: now, jpeg: encoded });
      while (jpegQueue.length > MAX_QUEUE_FRAMES) {
        jpegQueue.shift();
      }
    }

    captureRaf = requestAnimationFrame(sampleVideoLoop);
  }

  function startVideoSync() {
    resetVideoSync();
    contextZeroMs = performance.now();
    captureRaf = requestAnimationFrame(sampleVideoLoop);
  }

  window.addEventListener('club-audio-source', (event) => {
    const isExternal = Boolean(event.detail && event.detail.external);
    if (isExternal) {
      startVideoSync();
    } else {
      resetVideoSync();
    }

    const activeScore = ensureScore();
    if (!activeScore) {
      return;
    }
    if (isExternal) {
      activeScore.stop(false);
    } else if (playing) {
      activeScore.start();
    }
  });

  window.openSlavedBridge = {
    start() {
      playing = true;
      runAfterFirstGesture(() => {
        const activeScore = ensureScore();
        if (activeScore && !(window.clubAudioFrame && window.clubAudioFrame.active)) {
          activeScore.start();
        }
      });
    },
    openMusicSource() {
      if (typeof window.openClubMusicSource === 'function') {
        window.openClubMusicSource();
      }
    },
    resonate() {
      const activeScore = ensureScore();
      if (activeScore) {
        activeScore.resonate();
      }
    },
    setRoomDistance(distance) {
      window.clubRoomDistance = Math.max(0, Math.min(1, Number(distance) || 0));
    },
    setDynamics(energy, tipsiness) {
      const activeScore = ensureScore();
      if (activeScore && typeof activeScore.setDynamicState === 'function') {
        activeScore.setDynamicState(energy, tipsiness);
      }
    },
    setHudVisible(visible) {
      document.body.classList.toggle('hud-hidden', !visible);
    },
    readFrame() {
      const external = window.clubAudioFrame;
      if (external && external.active) {
        return readExternalFrame(external);
      }
      return readInternalFrame();
    },
    readVideoJpeg() {
      const external = window.clubAudioFrame;
      if (!external || !external.active || !hasLiveVideoTrack()) {
        return '';
      }
      if (!captureRaf) {
        contextZeroMs = external.time !== undefined
          ? performance.now() - (external.time + FALLBACK_DELAY_SEC) * 1000
          : performance.now();
        captureRaf = requestAnimationFrame(sampleVideoLoop);
      }
      if (!(external.videoReady ?? external.ready) || external.time === undefined) {
        return '';
      }

      // Match the exact AudioContext timestamp currently reaching the speakers.
      const dueMs = contextZeroMs + external.time * 1000 + PIPELINE_LEAD_MS;
      let readyJpeg = '';
      while (jpegQueue.length > 0 && jpegQueue[0].timeMs <= dueMs) {
        readyJpeg = jpegQueue.shift().jpeg;
      }

      if (!readyJpeg) {
        return lastDeliveredJpeg ? 'SAME' : '';
      }
      lastDeliveredJpeg = readyJpeg;
      return readyJpeg;
    },
  };
})();
