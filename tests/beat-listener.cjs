// Feeds simulated phone recordings to the beat listener, through the same spectrum an AnalyserNode gives.
const assert = require('node:assert');
require('../godot/web/beat-listener.js');

const RATE = 44100;
const SIZE = 2048;
let seed = 7;
const random = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const noise = () => random() * 2 - 1;
const twiddles = Array.from({ length: SIZE / 2 }, (_, k) => [Math.cos(2 * Math.PI * k / SIZE), -Math.sin(2 * Math.PI * k / SIZE)]);
const blackman = Array.from({ length: SIZE }, (_, n) => 0.42 - 0.5 * Math.cos(2 * Math.PI * n / SIZE) + 0.08 * Math.cos(4 * Math.PI * n / SIZE));

function readSpectrum(sound, end) {
  const re = new Float64Array(SIZE);
  const im = new Float64Array(SIZE);
  for (let i = 0, j = 0; i < SIZE; i += 1) {
    re[j] = (sound[end - SIZE + i] || 0) * blackman[i];
    let bit = SIZE >> 1;
    while (j & bit) { j ^= bit; bit >>= 1; }
    j |= bit;
  }
  for (let len = 2; len <= SIZE; len *= 2) {
    for (let start = 0; start < SIZE; start += len) {
      for (let k = 0; k < len / 2; k += 1) {
        const [c, s] = twiddles[k * SIZE / len];
        const a = start + k;
        const b = a + len / 2;
        const x = re[b] * c - im[b] * s;
        const y = re[b] * s + im[b] * c;
        re[b] = re[a] - x; im[b] = im[a] - y;
        re[a] += x; im[a] += y;
      }
    }
  }
  return Array.from({ length: SIZE / 2 }, (_, k) => 20 * Math.log10(Math.hypot(re[k], im[k]) / SIZE + 1e-10));
}

const makeSound = (seconds) => new Float32Array(seconds * RATE);
const addNoise = (sound, level) => sound.forEach((_, i) => { sound[i] += noise() * level; });

function addHit(sound, at, level, decay, voice) {
  const start = Math.round(at * RATE);
  for (let i = 0; i < decay * 6 * RATE && start + i < sound.length; i += 1) {
    sound[start + i] += level * Math.exp(-i / RATE / decay) * voice(i / RATE);
  }
}

// A four-on-the-floor track as a phone hears it: little deep bass, off-beat hats, claps and a bass line.
function addMusic(sound, bpm, level, from = 0, to = sound.length / RATE) {
  const beat = 60 / bpm;
  for (let n = 0; from + n * beat < to; n += 1) {
    const at = from + n * beat;
    addHit(sound, at, level, 0.06, (t) => 0.4 * Math.sin(2 * Math.PI * (60 * t + 4 * (1 - Math.exp(-t * 30)))) + 0.3 * noise() * Math.exp(-t * 200));
    addHit(sound, at + beat / 2, level * 0.35, 0.02, noise);
    if (n % 2) addHit(sound, at, level * 0.4, 0.04, noise);
    [0.25, 0.5, 0.75].forEach((part, idx) => addHit(sound, at + beat * part, level * 0.25, 0.08, (t) => Math.sin(2 * Math.PI * [220, 262, 196, 247][(n + idx) % 4] * t)));
  }
}

// Syllables of uneven length and pitch.
function addSpeech(sound, level) {
  for (let at = 0.2; at < sound.length / RATE; at += 0.12 + random() * 0.45 + (random() < 0.12 ? 0.7 : 0)) {
    const pitch = 110 + random() * 120;
    const loud = level * (0.4 + random() * 0.6);
    addHit(sound, at, loud, 0.05 + random() * 0.08, (t) => Math.min(1, t * 40) * [1, 2, 3, 5, 8].reduce((sum, h) => sum + Math.sin(2 * Math.PI * pitch * h * t) / h, 0) * 0.4);
  }
}

function listen(sound, fps = 60, onFrame = () => {}) {
  const listener = new BeatListener();
  let before = 0;
  for (let t = 0.05; t < sound.length / RATE; t += (1 + noise() * 0.15) / fps) {
    listener.update(readSpectrum(sound, Math.floor(t * RATE)), RATE, SIZE, t);
    assert.ok(listener.beat >= before, 'the beat never runs backwards');
    before = listener.beat;
    onFrame(listener, t);
  }
  return listener;
}

const wrap = (value) => value - Math.round(value);
const report = [];
// Very fast or slow music may be followed at half or double tempo: still on the beat.
const pace = (heard, bpm) => [1, 0.5, 2].find((ratio) => Math.abs(heard / ratio - bpm) <= 2) || 1;

for (const [bpm, level, room, fps] of [[90, 0.3, 0.004, 60], [104, 0.3, 0.004, 30], [120, 0.02, 0.0008, 60], [128, 0.5, 0.03, 30], [140, 0.3, 0.01, 60], [160, 0.3, 0.004, 60]]) {
  const sound = makeSound(16);
  addNoise(sound, room);
  addMusic(sound, bpm, level);
  let lockedAt = null;
  const errors = [];
  const listener = listen(sound, fps, (state, t) => {
    if (state.locked && lockedAt === null) lockedAt = t;
    if (t > 11) {
      const own = pace(state.bpm, bpm);
      const slower = Math.min(1, own);
      errors.push(Math.abs(wrap(state.beat / slower - t * bpm / 60 * own / slower)) * 60 / bpm * slower / own);
    }
  });
  const late = errors.sort((a, b) => a - b)[Math.floor(errors.length * 0.95)];
  report.push(`music ${bpm} bpm at ${fps} fps: ${listener.locked ? listener.bpm : 'none'}, locked at ${lockedAt?.toFixed(1)} s, off by ${(late * 1000).toFixed(0)} ms`);
  listener.check = () => {
    assert.ok(listener.locked, `${bpm} bpm is found`);
    assert.ok(Math.abs(listener.bpm / (bpm > 145 ? pace(listener.bpm, bpm) : 1) - bpm) <= 2, `${bpm} bpm is read as ${listener.bpm}`);
    assert.ok(lockedAt < 8, `${bpm} bpm is found in time`);
    assert.ok(late < 0.08, `${bpm} bpm beats land on the kicks`);
  };
  report.push(listener.check);
}

for (const [name, fill] of [['silence', () => {}], ['room noise', (s) => addNoise(s, 0.02)], ['speech', (s) => { addNoise(s, 0.003); addSpeech(s, 0.3); }], ['more speech', (s) => { addNoise(s, 0.003); addSpeech(s, 0.3); }]]) {
  const sound = makeSound(20);
  fill(sound);
  let locked = 0;
  let frames = 0;
  listen(sound, 60, (state) => { frames += 1; locked += state.locked; });
  report.push(`${name}: locked ${(100 * locked / frames).toFixed(0)}% of the time`);
  report.push(() => assert.ok(locked / frames < 0.1, `${name} is not a beat`));
}

{
  const sound = makeSound(38);
  addNoise(sound, 0.004);
  addMusic(sound, 110, 0.3, 0, 13);
  addMusic(sound, 132, 0.3, 13, 26);
  const seen = {};
  listen(sound, 60, (state, t) => { for (const mark of [12, 25, 37]) if (t < mark) seen[mark] = state.locked ? state.bpm : null; });
  report.push(`110, then 132, then nothing: ${JSON.stringify(seen)}`);
  report.push(() => { assert.ok(Math.abs(seen[12] - 110) <= 1.5 && Math.abs(seen[25] - 132) <= 1.5, 'follows a tempo change'); assert.equal(seen[37], null, 'lets go when the music stops'); });
}

{
  // Heavily compressed tab-audio master (-6 LUFS sustained sub-bass + distorted lead + kick).
  const sound = makeSound(16);
  const bpm = 135;
  const beat = 60 / bpm;
  let leadPhase = 0;
  for (let i = 0; i < sound.length; i += 1) {
    const t = i / RATE;
    const b = t / beat;
    const ph = b - Math.floor(b);
    const duck = 1 - 0.32 * Math.exp(-ph * beat * 14);
    const kick = 0.85 * Math.exp(-ph * beat * 14) * Math.sin(2 * Math.PI * (52 * ph * beat + 3 * (1 - Math.exp(-ph * beat * 40))));
    const sub = 0.65 * duck * Math.sin(2 * Math.PI * 46.25 * t);
    leadPhase += (440 + 60 * Math.sin(t * 3)) / RATE;
    const lead = 0.42 * duck * Math.tanh(4 * ((leadPhase % 1) * 2 - 1));
    sound[i] = Math.tanh((kick + sub + lead) * 2.6);
  }
  const errors = [];
  const listener = listen(sound, 60, (state, t) => {
    if (t > 8) errors.push(Math.abs(wrap(state.beat - t * bpm / 60)) * 60 / bpm);
  });
  const late = errors.sort((a, b) => a - b)[Math.floor(errors.length * 0.95)];
  report.push(`brickwall tab master 135 bpm: ${listener.locked ? listener.bpm : 'none'}, off by ${(late * 1000).toFixed(0)} ms`);
  report.push(() => {
    assert.ok(listener.locked && Math.abs(listener.bpm - 135) <= 2, `brickwall 135 bpm is read as ${listener.bpm}`);
    assert.ok(late < 0.06, 'brickwall master beats land cleanly on the kicks');
  });
}

report.filter((line) => typeof line === 'string').forEach((line) => console.log(line));
report.filter((line) => typeof line === 'function').forEach((check) => check());
console.log('OK: beat listener checks passed.');
