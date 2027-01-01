(() => {
  'use strict';

  // Finds a steady beat in room sound. Works on relative level changes, because phone microphones
  // lose the deep bass and every room has its own volume.
  const BANDS = [[50, 200, 1], [200, 800, 0.7], [800, 3000, 0.5], [3000, 9000, 0.35]]; // From Hz, to Hz, weight.
  const SILENCE_DB = -100;
  const FLUX_FLOOR_DB = -80;
  const FLUX_GATE_DB = 1.8;
  const FLUX_SCALE = 0.06;
  const FLOOR_RISE_DB = 3; // Per second: how fast the ambient level adapts upwards.
  const PEAK_FALL_DB = 2; // Per second: how fast the loudest level is forgotten.
  const NOISE_RANGE_DB = 6; // Smaller swings are noise; from MUSIC_RANGE_DB on, a band counts fully.
  const MUSIC_RANGE_DB = 16;
  const GRID_HZ = 50;
  const HISTORY = GRID_HZ * 8;
  const MIN_HISTORY = GRID_HZ * 4;
  const ESTIMATE_SEC = 0.5;
  const MIN_BPM = 75;
  const MAX_BPM = 170;
  const IDLE_BPM = 120;
  const COMMON_BPM = 125; // Settles half and double tempo ties.
  const ROW_SEC = 6.5; // Recent sound used to place the beats.
  const LOCK_SCORE = 0.3;
  const HOLD_SCORE = 0.18;
  const HOLD_MISSES = 6; // Three seconds without a clear beat release the lock.
  const LATENCY_SEC = 0.045; // Microphone and spectrum window.

  const clamp = (value, low, high) => Math.max(low, Math.min(high, value));
  const wrapHalf = (value) => value - Math.round(value);

  function readBandDb(spectrum, binHz, low, high) {
    const first = Math.max(1, Math.ceil(low / binHz));
    const last = Math.min(spectrum.length - 1, Math.floor(high / binHz));
    let power = 0;
    for (let bin = first; bin <= last; bin += 1) {
      power += 10 ** (spectrum[bin] / 10);
    }
    return Math.max(SILENCE_DB, 10 * Math.log10(power + 1e-12));
  }

  function smoothAndCenter(values) {
    const at = (idx) => values[clamp(idx, 0, values.length - 1)];
    const smooth = values.map((value, idx) => (at(idx - 2) + 2 * at(idx - 1) + 3 * value + 2 * at(idx + 1) + at(idx + 2)) / 9);
    const mean = smooth.reduce((sum, value) => sum + value, 0) / smooth.length;
    return smooth.map((value) => value - mean);
  }

  function readBetween(values, position) {
    const low = Math.floor(position);
    const share = position - low;
    return (values[low] || 0) * (1 - share) + (values[low + 1] || 0) * share;
  }

  // How well the sound repeats after one, two, three and four beats: 1 is a perfect loop.
  function scoreTempos(values) {
    const power = values.reduce((sum, value) => sum + value * value, 0) / values.length;
    if (power < 1e-4) {
      return [];
    }
    const longest = Math.ceil((GRID_HZ * 60 / MIN_BPM) * 4) + 2;
    const repeats = [];
    for (let lag = 0; lag < Math.min(longest, values.length - 1); lag += 1) {
      let sum = 0;
      for (let idx = lag; idx < values.length; idx += 1) {
        sum += values[idx] * values[idx - lag];
      }
      repeats.push(sum / (values.length - lag) / power);
    }
    const scores = [];
    for (let bpm = MIN_BPM; bpm <= MAX_BPM; bpm += 0.5) {
      const lag = GRID_HZ * 60 / bpm;
      const matches = [1, 2, 3, 4].map((count) => readBetween(repeats, lag * count));
      const mean = matches.reduce((sum, match) => sum + match, 0) / matches.length;
      // The weakest match counts too: dotted rhythms fool the mean, but miss some of the four beats.
      scores.push({ bpm, score: (mean + Math.min(...matches)) / 2 });
    }
    return scores;
  }

  // Slides a row of evenly spaced beats over the recent sound and keeps where it lands on the loudest hits.
  // Strength is the weaker of the odd and even beats: a wrong tempo alternates loud and quiet ones.
  function fitBeatRow(values, bpm) {
    const period = GRID_HZ * 60 / bpm;
    const beats = 2 * Math.floor(Math.min(values.length - 1 - period, ROW_SEC * GRID_HZ) / period / 2);
    let offset = 0;
    let loudest = -Infinity;
    let strength = 0;
    for (let shift = 0; shift < period; shift += 0.5) {
      const halves = [0, 0];
      for (let count = 0; count < beats; count += 1) {
        halves[count % 2] += readBetween(values, values.length - 1 - shift - count * period) / beats * 2;
      }
      if (halves[0] + halves[1] > loudest) {
        loudest = halves[0] + halves[1];
        strength = Math.min(...halves);
        offset = shift;
      }
    }
    return { offset, strength };
  }

  // Tempos that repeat well, ranked by how loud the hits under their beats are.
  function rankTempos(values, accents) {
    const scores = scoreTempos(values);
    const peaks = scores.filter(({ score }, idx) => score > 0.05
      && score >= (scores[idx - 1]?.score ?? -1) && score >= (scores[idx + 1]?.score ?? -1));
    const loudest = Math.max(...accents);
    return peaks.map(({ bpm, score }) => {
      const { offset, strength } = fitBeatRow(accents, bpm);
      const usual = Math.exp(-0.5 * (Math.log2(bpm / COMMON_BPM) / 0.6) ** 2);
      const accent = clamp(strength / loudest, 0, 1);
      return { bpm, score, offset, accent, rank: score * accent * accent * usual };
    });
  }

  class BeatListener {
    constructor() {
      this.reset();
    }

    reset() {
      this.floors = null;
      this.peaks = null;
      this.levels = BANDS.map(() => 0);
      this.prevSpectrum = null;
      this.all = [];
      this.low = [];
      this.slot = null;
      this.lastTime = null;
      this.nextEstimate = 0;
      this.misses = 0;
      this.phaseError = 0;
      this.pendingError = null;
      this.candidate = null;
      this.locked = false;
      this.bpm = IDLE_BPM;
      this.beat = 0;
      this.energy = 0;
      this.onset = false;
    }

    // spectrum: decibels per bin, as AnalyserNode gives them. time: seconds.
    update(spectrum, sampleRate, fftSize, time) {
      if (this.lastTime !== null && time - this.lastTime > 1) {
        const { beat, bpm } = this;
        this.reset();
        Object.assign(this, { beat, bpm });
      }
      const dt = this.lastTime === null ? 0 : Math.max(0, time - this.lastTime);
      this.lastTime = time;
      this.recordRise(spectrum, sampleRate / fftSize, time, dt);
      if (time >= this.nextEstimate) {
        this.nextEstimate = time + ESTIMATE_SEC;
        this.estimate(time);
      }
      this.advanceBeat(dt);
      return this;
    }

    measureFlux(spectrum, binHz) {
      if (!this.prevSpectrum || this.prevSpectrum.length !== spectrum.length) {
        this.prevSpectrum = Float32Array.from(spectrum);
        return [0, 0];
      }
      let allFlux = 0;
      let lowFlux = 0;
      for (let idx = 0; idx < BANDS.length; idx += 1) {
        const [low, high, weight] = BANDS[idx];
        const first = Math.max(1, Math.round((idx === 0 ? 40 : low) / binHz));
        const last = Math.min(spectrum.length - 1, Math.floor(high / binHz));
        if (last < first) {
          continue;
        }
        let sum = 0;
        for (let bin = first; bin <= last; bin += 1) {
          const rise = Math.max(FLUX_FLOOR_DB, spectrum[bin]) - Math.max(FLUX_FLOOR_DB, this.prevSpectrum[bin]) - FLUX_GATE_DB;
          if (rise > 0) {
            sum += rise;
          }
        }
        const bandFlux = (sum / (last - first + 1)) * FLUX_SCALE * weight;
        allFlux += bandFlux;
        if (idx < 2) {
          lowFlux += bandFlux;
        }
      }
      this.prevSpectrum.set(spectrum);
      return [allFlux, lowFlux];
    }

    recordRise(spectrum, binHz, time, dt) {
      const decibels = BANDS.map(([low, high]) => readBandDb(spectrum, binHz, low, high));
      const first = this.floors === null;
      this.floors = first ? decibels.slice() : this.floors.map((floor, idx) => Math.min(decibels[idx], floor + FLOOR_RISE_DB * dt));
      this.peaks = first ? decibels.slice() : this.peaks.map((peak, idx) => Math.max(decibels[idx], peak - PEAK_FALL_DB * dt));
      const levels = decibels.map((db, idx) => {
        const swing = clamp((this.peaks[idx] - this.floors[idx] - NOISE_RANGE_DB) / (MUSIC_RANGE_DB - NOISE_RANGE_DB), 0, 1);
        return swing * 10 ** ((db - this.peaks[idx]) / 20);
      });
      const rises = levels.map((level, idx) => Math.max(0, level - this.levels[idx]) * BANDS[idx][2]);
      const [allFlux, lowFlux] = this.measureFlux(spectrum, binHz);
      this.levels = levels;

      const slot = Math.floor(time * GRID_HZ);
      for (let next = this.slot === null ? slot : this.slot + 1; next <= slot; next += 1) {
        this.all.push(0);
        this.low.push(0);
      }
      this.slot = slot;
      this.all[this.all.length - 1] += rises.reduce((sum, rise) => sum + rise, 0) + allFlux;
      this.low[this.low.length - 1] += rises[0] + rises[1] + lowFlux;
      this.all = this.all.slice(-HISTORY);
      this.low = this.low.slice(-HISTORY);

      this.energy += (Math.max(...levels) - this.energy) * Math.min(1, dt * 6);
    }

    estimate(time) {
      if (this.all.length < MIN_HISTORY) {
        return;
      }
      const values = smoothAndCenter(this.all);
      const low = smoothAndCenter(this.low);
      const accents = values.map((value, idx) => value + low[idx]); // Low sounds count double.
      const scores = rankTempos(values, accents);
      const pick = (list) => list.reduce((best, item) => (!best || item.rank > best.rank ? item : best), null);
      let best = pick(scores);
      if (best && this.locked) {
        // Keep the current tempo unless another one is clearly better.
        const near = pick(scores.filter((item) => Math.abs(item.bpm / this.bpm - 1) < 0.04));
        best = near && near.rank > best.rank * 0.92 ? near : best;
      }
      if (!best || best.score < (this.locked ? HOLD_SCORE : LOCK_SCORE)) {
        this.misses += 1;
        this.candidate = null;
        this.phaseError = 0;
        if (this.misses >= HOLD_MISSES) {
          this.locked = false;
        }
        return;
      }
      this.misses = 0;
      const agreed = this.candidate !== null && Math.abs(best.bpm / this.candidate - 1) < 0.03;
      this.candidate = best.bpm;
      if (!agreed) {
        return; // A tempo must be heard twice in a row.
      }
      const wasLocked = this.locked;
      this.locked = true;
      this.bpm = best.bpm;
      this.alignPhase(best.offset, time, wasLocked);
    }

    alignPhase(offset, time, wasLocked = true) {
      const sinceBeat = offset / GRID_HZ + (time * GRID_HZ - this.slot - 0.5) / GRID_HZ + LATENCY_SEC;
      const error = wrapHalf(sinceBeat * this.bpm / 60 - this.beat);
      // Once locked, a big jump must show up twice so one odd bar cannot flip the beat.
      const trusted = !wasLocked || Math.abs(error) < 0.2 || (this.pendingError !== null && Math.abs(wrapHalf(error - this.pendingError)) < 0.15);
      this.pendingError = error;
      this.phaseError = trusted ? error : 0;
    }

    // Always moves forward: corrections only stretch or shorten the beat a little.
    advanceBeat(dt) {
      const step = dt * this.bpm / 60;
      const shift = clamp(this.phaseError * Math.min(1, dt * 4), -step * 0.4, step * 0.4);
      const before = Math.floor(this.beat);
      this.phaseError -= shift;
      this.beat += step + shift;
      this.onset = this.locked && Math.floor(this.beat) > before;
    }
  }

  globalThis.BeatListener = BeatListener;
})();
