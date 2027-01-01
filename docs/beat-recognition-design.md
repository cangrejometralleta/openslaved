# Slave of Disco — Beat Recognition & External Rhythm Design

Engineering specification for real-time beat tracking, 2-second lookahead audio/video phase synchronization, and adaptive human tap scoring across shared browser tabs (`src/tab-audio.js`) and room microphones (`godot/web/mic-audio.js`). Complements the gameplay rules in [game-design.md](game-design.md), the built-in acid synthesizer specification in [audio-design.md](audio-design.md), and the 3D heart/HUD architecture in [technical-design.md](technical-design.md).

---

## 1. Problem Statement: Why Tab Audio Was Harder Than Built-In Audio

On the built-in soundtrack (`src/audio.js`), the game generates audio and beat positions from the same deterministic `135.0 BPM` clock (`0 ms` estimator jitter, uncompromising four-on-the-floor kick on every beat). When players switched to **Music · M** (sharing a YouTube, Spotify, SoundCloud, or Bandcamp tab via `getDisplayMedia`), hitting beats with `Space` became dramatically harder due to five compounding failure modes:

| # | Layer | Legacy Failure Mode | Measured Impact |
| --- | --- | --- | --- |
| **1** | `src/tab-audio.js` (`PulseTracker`) | Single-band (`35–220 Hz`) RMS threshold detector required bass RMS to drop by `25–30%` between kicks to re-arm, and required `≥ 70%` of raw onset intervals to stay within `±18%` of the median. | **`0%` BPM lock** on tracks with rolling 16th-note basslines or sustained bass guitars; silently fell back to an unsynchronized `120 BPM` clock. |
| **2** | `src/tab-audio.js` (`livePhase` + `AnalyserNode`) | `analyser.smoothingTimeConstant = 0.35` smeared transients by `~50–70 ms`, and `livePhase = Math.round(livePhase / 2π) * 2π` hard-snapped phase on every raw bass spike. | `frame.beat` jumped backward (triggering `"duplicate"` rejections in `RhythmState`) or jumped forward right across the player's `Space` press. |
| **3** | `godot/web/beat-listener.js` (`recordRise`) | `NOISE_RANGE_DB = 6 dB` gated out bands whose dynamic swing (`peak - floor`) stayed under `6 dB`, and `BANDS[0]` started at `50 Hz` (`Math.ceil(50 / 23.44) = bin 3 = 70.3 Hz`), excluding `45–65 Hz` kick fundamentals in bin 2 (`46.9 Hz`). | On `-6 LUFS` brickwall-limited club masters (`crest ≈ 2.78`), summed band ranges measured `[2.94, 5.93, 5.54, 3.51] dB`—clamping all four bands to `0.0` (**`0%` lock** at `135–148 BPM`). |
| **4** | `beat-listener.js` & `tab-audio.js` delay queue | On first tempo lock (`wasLocked === false`), `alignPhase` ignored phase errors `≥ 0.2` beats (~`60%` of random idle starts) for an extra cycle, and queuing raw `phase` `2 s` early wasted the `2 s` lookahead buffer. | Up to `180°` out-of-phase beats right after locking, plus an extra `2 s` delay before tempo/phase corrections reached the player. |
| **5** | `godot/core/rhythm_state.gd` | Applied the same rigid `±0.15 s` single-beat window and `1.2 s` combo timeout used for the deterministic internal synth, with zero compensation for Bluetooth/OS output latency or halftime/half-tempo locks. | Unreported headphone latency (`80–190 ms`) + `~35 ms` FFT tracker variance left almost zero late-side margin, and nodding on `1 & 3` or playing `160+ BPM` tracks locked at `80+ BPM` wiped combos. |

---

## 2. End-to-End Architecture

```mermaid
flowchart LR
    subgraph BrowserCapture["Shared Tab Pipeline (src/tab-audio.js + beat-listener.js)"]
        STREAM["getDisplayMedia (Audio + Video)"] --> SRC["MediaStreamSource (t)"]
        SRC --> ANA["AnalyserNode (fftSize 2048, smoothing 0)"]
        ANA --> BL["BeatListener (4-Band Swing + Per-Bin Spectral Flux)"]
        ANA --> MEL["melodicContour -> analysisQueue (2s)"]
        SRC --> DLY["DelayNode (syncDelay = 2.0s)"]
        DLY --> ROOM["createRoomSound (Room Muffle)"]
        ROOM --> SPK["Speakers (due = t - 2.0s - outputLatency)"]
        BL -->|"2s Lookahead Projection"| PLL["Monotonic speakerBeat PLL at due"]
        STREAM --> VID["Video Capture Queue (2s) -> videoReady"]
    end

    subgraph GodotCore["Godot 4.8 Rhythm Core"]
        PLL --> BRG["audio-bridge.js -> AudioProvider"]
        MEL --> BRG
        VID -->|"readVideoJpeg (never gated by beat lock)"| BRG
        BRG --> RS["RhythmState (0.21s Window + Phase Bias + Halftime/Half-Beat)"]
        BRG --> HBS["HeartbeatState -> HudHeart & 3D DanceHearts"]
        RS --> HBS
    end
```

---

## 3. Hybrid Spectral Onset & Tempo Estimation (`godot/web/beat-listener.js`)

Both desktop tab capture (`src/tab-audio.js`) and mobile room-microphone listening (`godot/web/mic-audio.js`) share `BeatListener`, ensuring improvements benefit every external music path.

### 3.1. Why Per-Bin Log-Spectral Flux Solves Brickwall Masters

In heavily compressed digital releases (`-6 LUFS` electronic, rock, and pop masters), a brickwall limiter holds total broadband and sub-band RMS nearly constant: when a kick drum attacks at `45–120 Hz` (`+6..+12 dB` in those narrow bins), the limiter simultaneously ducks sustained bassline and lead synth bins by `-2..-4 dB`. Summing power across a whole band *before* differentiating cancels the attack against the ducking (`peak - floor < 6 dB`), starving band-envelope detectors.

`BeatListener` combines two complementary onset signals at `GRID_HZ = 50 Hz` (`20 ms` time slots over an `8 s` rolling history):

1. **Adaptive 4-Band Relative Envelope Rise (`recordRise`):**
   - Bands: `50–200 Hz` (weight `1.0`), `200–800 Hz` (`0.7`), `800–3000 Hz` (`0.5`), `3000–9000 Hz` (`0.35`).
   - Tracks rising ambient floors (`+3 dB/s`) and decaying peaks (`-2 dB/s`), scaling each band by its dynamic swing between `NOISE_RANGE_DB = 6 dB` and `MUSIC_RANGE_DB = 16 dB`. Ideal for acoustic room recordings with background HVAC noise.
2. **Half-Wave Rectified Per-Bin Log-Spectral Flux (`measureFlux`):**
   - Extends band 0 down to **`40 Hz`** (`bin 2 ≈ 46.9 Hz` at `48 kHz`, capturing `45–65 Hz` kick fundamentals).
   - For each FFT bin $k$ in band $b$, clamps silence below `FLUX_FLOOR_DB = -80 dB` and accumulates only positive bin-level dB jumps exceeding `FLUX_GATE_DB = 1.8 dB`:

   $$\Phi_b(t) = \frac{w_b \cdot \alpha}{|B_b|} \sum_{k \in B_b} \max\!\Big(0,\; \tilde{S}_t[k] - \tilde{S}_{t-1}[k] - \gamma\Big), \qquad \tilde{S}_t[k] = \max(-80, S_t[k])$$

   where $\alpha = 0.06$ (`FLUX_SCALE`) and $\gamma = 1.8\text{ dB}$ (`FLUX_GATE_DB`).
   - Ducked sustained bins produce $\tilde{S}_t[k] - \tilde{S}_{t-1}[k] < 0$ and are discarded by $\max(0, \cdot)$, while attacking kick, snare, and hi-hat bins register sharp periodic spikes even under heavy brickwall limiting.
   - Stationary noise fluctuates randomly within `~1.8 dB` without 4-beat periodicity, and speech syllables lack periodic 4-beat autocorrelation, preserving `0%` false-lock rates.

### 3.2. Tempo Autocorrelation, Beat-Row Phase Fitting & Immediate First-Lock Alignment

Every `ESTIMATE_SEC = 0.5 s` (once `4 s` of history is buffered):

1. **4-Lag Autocorrelation (`scoreTempos`):** evaluates candidate tempos from `75` to `170 BPM` in `0.5 BPM` increments at lags $1\tau, 2\tau, 3\tau, 4\tau$. Scoring uses $\frac{1}{2}\big(\text{mean} + \min_{m \in \{1..4\}} r(m\tau)\big)$ so dotted rhythms (`3:2` / `3:4` patterns) cannot fool the mean when one of the four beats misses.
2. **Even/Odd Beat-Row Phase Search (`fitBeatRow`):** slides a comb of beats across the last `6.5 s` of low-weighted accents (`all + low`) in `0.5`-slot (`10 ms`) increments. Row strength uses $\min(\text{oddBeats}, \text{evenBeats})$ so half/double-tempo aliases with empty off-beats are penalized, weighted by a gentle log-Gaussian prior centered at `COMMON_BPM = 125`.
3. **Two-Estimate Lock & Immediate Initial Phase Alignment (`alignPhase`):**
   - A candidate tempo must agree within `3%` on two consecutive estimates before `locked` becomes `true`.
   - On the **initial transition** into lock (`!wasLocked`), `phaseError` is accepted immediately regardless of magnitude (`|error| >= 0.2`), eliminating the legacy holdoff where random pre-lock idle phase left the beat `180°` inverted. Once already locked (`wasLocked === true`), phase jumps `≥ 0.2` beats must still appear twice in a row so a single syncopated fill cannot flip the beat.
4. **Monotonic Beat Advancement (`advanceBeat`):** phase corrections stretch or compress `dt * bpm / 60` by at most `±40%`, guaranteeing `beat` never moves backward.

### 3.3. Benchmark Results (`tests/beat-listener.cjs` & Synthetic Genre Suite)

| Test Signal | Legacy `PulseTracker` | Vanilla Mic `BeatListener` | Hybrid Flux `BeatListener` |
| --- | --- | --- | --- |
| Rolling 16th-bass club (`128 BPM`) | `0%` BPM lock | `100%` lock (`128 BPM`) | **`100%` lock (`128 BPM`, `24/24` hits)** |
| Rock / pop sustained bass (`120 BPM`) | `0%` BPM lock | `98%` lock (`120 BPM`) | **`98%` lock (`120 BPM`, `21/22` hits)** |
| Brickwall `-6 LUFS` master (`105 BPM`) | `0%` BPM lock | `100%` lock (`41 ms` P95) | **`100%` lock (`105 BPM`, `41 ms` P95)** |
| Brickwall `-6 LUFS` master (`126 BPM`) | `0%` BPM lock | `11%` lock (`225 ms` P95) | **`100%` lock (`126.5 BPM`, `40 ms` P95)** |
| Brickwall `-6 LUFS` master (`135 BPM`) | `0%` BPM lock | `0%` BPM lock | **`100%` lock (`135 BPM`, `21–39 ms` P95)** |
| Brickwall `-6 LUFS` master (`148 BPM`) | `0%` BPM lock | `0%` BPM lock | **`100%` lock (`149 BPM`, `46 ms` P95)** |
| Phone-mic recordings (`90–160 BPM`, `30/60 fps`) | N/A | `100%` (`33–61 ms` P95) | **`100%` (`33–63 ms` P95)** |
| Non-music (`silence`, `room noise`, `speech`) | False triggers on speech bass | `0%` locked | **`0%` locked** |

---

## 4. Two-Second Lookahead Phase Projection (`src/tab-audio.js`)

Shared tabs intentionally pass audio through a `2.0 s` Web Audio `DelayNode` (`syncDelay = 2`) and buffer 15–24 fps video frames for `2.0 s` so projected video on the club screens and room-muffled audio reach the player simultaneously.

Instead of queuing stale phase estimates into `analysisQueue` `2 s` early, `tab-audio.js` feeds the **un-delayed** `MediaStreamSource` into `BeatListener` (`analyser.smoothingTimeConstant = 0`) and projects the locked beat clock backward onto the exact audio timestamp `due` currently exiting the speakers:

$$\text{due} = t - \Delta_{\text{sync}} - L_{\text{out}}, \qquad \text{targetBeat}(\text{due}) = \big(\text{beat}_t + \varepsilon_t\big) - (t - \text{due}) \cdot \frac{\text{BPM}}{60}$$

where $\Delta_{\text{sync}} = 2.0\text{ s}$ and $L_{\text{out}} = \text{outputLatency} \parallel \text{baseLatency} \parallel 0$.

### Monotonic Speaker-Side PLL & Video Decoupling

1. **Zero-Latency First Lock:** when `BeatListener` achieves its first lock (`!hasLocked`), `speakerBeat` snaps **forward** onto `targetBeat`'s exact fractional phase (`speakerBeat += diff >= 0 ? diff : diff + 1`). Because `BeatListener` has already analyzed `2.0 s` of audio during the initial `Syncing 2s…` buffer, `hasLocked` typically engages within `~2.5 s` of audible playback with near-zero initial phase offset.
2. **Smooth Monotonic Tracking:** on subsequent frames while locked, `speakerBeat` slews toward `targetBeat` by clamping phase correction to `±45%` of `step = dt * bpm / 60`, preventing backward beat jumps while tracking tempo changes smoothly.
3. **Breakdown Hold vs. Initial Gate (`hasLocked`):**
   - Before the first tempo lock of a shared tab (`!hasLocked`), `frame.ready` stays `false`: the HUD heart displays `SYNC...` and tapping `Space` shows `"Listening for the beat..."` instead of penalizing the player against an unaligned `120 BPM` fallback clock.
   - Once locked (`hasLocked === true`), `frame.ready` remains `true` across brief mid-song drumless breakdowns (holding the song's last locked BPM so players do not lose an active `x2..x4` combo during a 4-bar vocal or synth bridge).
4. **Independent Video Readiness (`videoReady`):** `audio-bridge.js` (`readVideoJpeg`) checks `external.videoReady ?? external.ready` (`due >= 0 && frame.time !== undefined`), guaranteeing shared tab video renders on the club screens right after the `2 s` buffer even on ambient intros or talk videos with no beat lock.

---

## 5. Adaptive Human Rhythm Scoring (`rhythm_rules.gd`, `rhythm_state.gd`, `heartbeat_state.gd`)

Even with accurate spectral beat tracking, external music introduces physical and musical variables absent from the built-in synth: unreported Bluetooth/HDMI headphone latency (`80–200 ms`), `~30–40 ms` acoustic onset spread across diverse drum mixes, slower song tempos (`75–95 BPM`), halftime head-nodding (`1 & 3` or `2 & 4`), and half-tempo locks (`75–100 BPM` on `150–200 BPM` tracks).

`RhythmState` keeps all built-in synth rules unchanged (`external == false`) while activating four adaptations when `frame.external_active == true`:

| Parameter / Mechanism | Built-In Synth (`external = false`) | Shared Tab / Mic (`external = true`) | Purpose |
| --- | --- | --- | --- |
| **Whole-Beat Hit Window** | `HIT_WINDOW_SECONDS = 0.15 s` | `EXTERNAL_HIT_WINDOW_SECONDS = 0.21 s` | Absorbs `~35 ms` live FFT estimator variance + human tap variance on unfamiliar tracks. |
| **Auto-Calibrated Phase Bias** | `0.0` (reset automatically) | `external_phase_bias` (`EMA = 0.30`, clamped to `±0.32` beats) | Learns consistent Bluetooth/OS audio latency from valid whole-beat hits (`phase - nearest_beat`) and shifts both hit detection and `HeartbeatState` `on_beat` cues to match what the player hears. |
| **Allowed Beat Cadence** | Every beat (`max_step = 1`) | Every `1` or `2` beats (`EXTERNAL_MAX_BEAT_STEP = 2`) | Preserves combo when tapping halftime (`1 & 3` or `2 & 4`) or skipping one syncopated beat. |
| **Combo Idle Timeout** | `ENERGY_DECAY_DELAY = 1.20 s` | `EXTERNAL_DECAY_DELAY = 1.85 s` | Prevents combos from expiring between two-beat taps on slower `75–95 BPM` tracks (`2` beats at `75 BPM` = `1.60 s`). |
| **Double-Time Half-Beat Grid** | Disabled | Active when `bpm <= 100.0` (`0.13 s` half-beat window) | Lets players tap full-speed `150–200 BPM` beats cleanly when `BeatListener` locks onto half-tempo (`75–100 BPM`), while keeping a miss dead-zone against random mashing. |

---

## 6. Verification & Regression Tests

Run both the Node DSP suite and the headless Godot core test suite whenever modifying beat detection or rhythm scoring:

```sh
node tests/beat-listener.cjs
godot_console --headless --path godot --script res://tests/run_tests.gd
node tests/entry.cjs
```

- `tests/beat-listener.cjs` verifies monotonic beat progression, `< 80 ms` 95th-percentile kick alignment across `90–160 BPM` (`30` and `60 fps`), `< 60 ms` alignment on a `-6 LUFS` brickwall-compressed `135 BPM` acid/lead master, live tempo transition tracking (`110 → 132 → silence`), and `< 10%` (`0%` actual) false locks on silence, room noise, and speech.
- `godot/tests/run_tests.gd` (`test_external_audio_calibrates_latency_and_allows_halftime`) verifies `+190 ms` headphone-latency adaptation (`external_phase_bias`), halftime two-beat combo retention, double-time `0.5`-beat scoring on an `85 BPM` half-tempo lock, and strict preservation of all `0.15 s` internal-synth rules.
