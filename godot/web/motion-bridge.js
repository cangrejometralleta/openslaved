(() => {
  'use strict';

  // Phone orientation adapter for Godot Web, which has no gyroscope input of its own.
  const GESTURES = ['touchend', 'click'];
  let on = false;
  let refused = false;
  let latest = '';

  function readOrientation(event) {
    if (event.alpha !== null && event.beta !== null) {
      latest = [event.alpha, event.beta, event.gamma || 0].join(',');
    }
  }

  function needsPermission() {
    return typeof window.DeviceOrientationEvent.requestPermission === 'function';
  }

  // iOS only grants access from inside a real tap, and Godot runs a frame later than the tap.
  function askOnGesture() {
    GESTURES.forEach((name) => window.removeEventListener(name, askOnGesture, true));
    if (!on) {
      return;
    }
    window.DeviceOrientationEvent.requestPermission()
      .then((answer) => { refused = answer !== 'granted'; })
      .catch(() => { refused = true; });
  }

  window.openSlavedMotion = {
    supported: () => 'DeviceOrientationEvent' in window,
    start() {
      on = true;
      refused = false;
      latest = '';
      window.addEventListener('deviceorientation', readOrientation);
      if (needsPermission()) {
        GESTURES.forEach((name) => window.addEventListener(name, askOnGesture, true));
      }
    },
    stop() {
      on = false;
      latest = '';
      window.removeEventListener('deviceorientation', readOrientation);
    },
    read: () => latest,
    denied: () => refused,
  };
})();
