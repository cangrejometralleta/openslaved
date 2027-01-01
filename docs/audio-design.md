# Slave of Disco — Dynamic Acid Audio Design

## 1. Reference Analysis (*Slave of God* Dance-Floor Capture)

Sampled via a 6-second Web Audio `AnalyserNode` (`fftSize = 4096`, `48 kHz`, `221` frames) across the main dance-floor gameplay section (`1:25`–`1:31`):

| Metric | Measured Value | Design Implication |
| --- | --- | --- |
| **Tempo** | `135.0 BPM` (`0.445s` median kick interval) | Driving club pace with heavy 2-beat downbeat accents |
| **Key & Root** | `F# minor` (`F#1 = 46.25 Hz`, `F#2 = 92.50 Hz`) | Same root, so the kick and the sub-bass stay in tune |
| **303 Filter Sweep** | `P10 = 703 Hz`, `Median = 1066 Hz`, `P90 = 1570 Hz`, `Spikes = 1758–3450 Hz` | Mid-focused throat resonance that pierces above `3 kHz` only on accents |
| **Sub-Bass (`35–90 Hz`)** | `59.7%` of total energy | Massive sub-octave foundation (`+5.5 dB` shelf below `105 Hz`) |
| **Kick / Mid-Bass (`90–280 Hz`)** | `30.4%` of total energy (`90.1%` below `280 Hz`) | Overdriven, chest-thumping industrial 909 kick |
| **Acid Throat (`600–3200 Hz`)** | `9.0%` of total energy | Cascaded 24 dB/oct resonant ladder + `1150 Hz` peaking formant |
| **Highs (`3200–10000 Hz`)** | `0.9%` of total energy | Steep `3350 Hz` PA cabinet rolloff on the bass, kick and crunch. The maraca and the lead skip it on purpose (section 2) |
| **Crest Factor** | `2.80` average, collapsing to `1.97–2.18` on hits | Asymmetric diode wave-folding + brickwall master bus soft-clipping |

The reference guides tempo, tone and loudness only. The notes are original to this game.

### Original riff (semitones from `F#1 = 46.25 Hz`)

F# minor with a flat second (`G`), built on low `F#1` pulses, octave jumps and gaps. Four patterns alternate and mutate every four bars; this is the first:

```text
Step:   01   02   03   04   05   06   07   08   09   10   11   12   13   14   15   16
Note:   F#1  F#1  F#2   -   A1   F#1  F#2   -   F#1  A2   F#2   -   G1   F#1  E2   F#2
Semi:  [  0,   0,  12,   _,   3,   0,  12,   _,   0,  15,  12,   _,   1,   0,  10,  12 ]
```

---

## 2. Synthesis Topology (`src/audio.js`)

```mermaid
flowchart LR
    SAW["Sawtooth (F#1..A2)"] --> LPF1["LPF A (Q 14-21)"]
    SUB["Sub Square (-12 st)"] --> LPF1
    LPF1 --> LPF2["LPF B (Q 7-12)"]
    LPF2 --> FORM["Throat Peak (820-2200 Hz)"]
    FORM --> FUZZ["Asymmetric Diode + Foldback Fuzz"]
    FUZZ --> ENV["Step VCA + Echo Send"]
    ENV --> DUCK["Kick Sidechain Duck"]
    KICK["Overdriven Kick (185->46.25 Hz)"] --> KCLIP["Brickwall Kick Clipper + 420 Hz LPF"]
    PERC["Bandpass Industrial Crunch"] --> MIX["Club Mix Bus"]
    DUCK --> MIX
    KCLIP --> MIX
    MIX --> SUBSH["105 Hz Sub Shelf (+5.5 dB)"]
    SUBSH --> BCLIP["Master Brickwall Soft-Clipper"]
    BCLIP --> PACAB["3350 Hz Concrete PA Cabinet LPF"]
    PACAB --> LIM["Brickwall Limiter"]
    LEAD["Sustained Dual-Saw Lead"] --> LFUZZ["Throat Peak + Dual Asymmetric Fuzz + 1.18/2.15 kHz Formants + 4.65 kHz Cabinet"]
    LFUZZ --> TOP["Top Limiter"]
    LFUZZ --> CLOUD["Spectral Cloud (convolution)"]
    LFUZZ --> PONG["Ping-Pong Echo (3 steps, dirty repeats)"]
    MARACA["Maraca"] --> TOP
    MARACA -->|accents| CLOUD
    MARACA -->|accents| PONG
    CLOUD --> TOP
    PONG --> TOP
    TOP --> OUT["Master Volume"]
    LIM --> OUT
    OUT --> ROOM["Dynamic Room-Distance Muffle"]
```

### Maraca and lead

Two layers keep the club from being only bass and kick:

- **Maraca:** a shake on every sixteenth note, loudest between the kicks. The two directions of the shake use different noise bands (`5200 Hz` and `6600 Hz`).
- **Lead:** an original sustained dual-saw melody in `E4`–`G5`, built on `F#` minor with flat-second (`G`) and tritone/Dorian tension (`C5`, `D#5`, `E5`) plus low `E4`/`F#4` octave drops. Most bars lock to four core hooks while intermittent wild bars mutate degrees, syncopations, portamento slides and semitone/fifth double-stop rubs. It enters after one bar and rests for two in every sixteen.
- **Distortion:** the lead drives a wandering `~1180 Hz` throat pre-emphasis into two cascaded `4x`-oversampled asymmetric diode-foldback fuzz stages (`265 Hz` highpass between them so overlapping tails intermodulate without muddying the bass), sculpted by `1180 Hz` and `2150 Hz` formants and a `4650 Hz` speaker cabinet lowpass that opens with dancing energy and darkens with tipsiness.
- **Spectral cloud:** the lead and the maraca accents are convolved with a 2.4 s impulse built from 30 frozen partials of the riff's notes. Only the harmonics they share ring on, as a long metallic haze, which is distorted once more.
- **Echo:** repeats bounce between left and right every three steps, and each one is distorted again. Tipsiness makes them last longer. Cloud and echo dip on every kick.
- **Routing:** both join after the limiter. Before it, the bass squashes them until they cannot be heard.

---

## 3. Dynamic Gameplay Coupling (`audio_provider.gd` -> `audio-bridge.js` -> `src/audio.js`)

The default synthesizer is continuously driven by live club state rather than playing a static loop:

1. **Spatial Concrete Muffling (`roomDistance`: `0.0 → 1.0`)**:
   - On the dance floor (`0.0`), the PA cabinet runs wide open (`3350 Hz` post-fuzz cabinet).
   - Stepping into the entrance hall, smoking room, or restroom (`1.0`) sweeps `createRoomSound` exponentially down to **`460 Hz`** and attenuates gain by `78%`, leaving only the muffled sub-bass throb through the walls.
2. **Rhythm Combo & Dancing Energy (`energy`: `0.0 → 1.0`)**:
   - Tapping `Space` in time (`x1` → `x4` combo) and dancing (`B`) raises `energy`, which opens the filters of the riff (up to `3450 Hz`) and of the lead, so both sound brighter and harsher.
   - The arrangement does not depend on it: ghost kicks and rave stabs always play on fixed bars.
3. **Intoxication / Tipsiness Warp (`tipsiness`: `0.0 → 1.0`)**:
   - Sipping drinks (`Q`) warps auditory perception: introduces slow pitch drift/slur on acid slides (`+42ms` glide + pitch micro-wobble), boosts wet bandpass echo feedback (`0.30 → 0.52`), makes the lead's echo last longer, and narrows the PA cabinet (`3350 Hz → 2250 Hz`) for a thick, head-swimming club haze.
   - Drinking water or using the toilet in the restroom lowers `tipsiness` (by `0.30` and `0.55`), which brings the sharp sound back.
4. **Social Resonance (`resonate()`)**:
   - Ordering a glass at the bar, sharing a drink with a dancer, or lighting a cigarette in the smoking room spikes resonance to `1.0` and fires a spatialized distorted `F#` acid stab.

---

## 4. External Music (`tab-audio.js` & `mic-audio.js` -> `beat-listener.js`)

Both shared browser tabs on desktop (`tab-audio.js`) and room sound on phones (`mic-audio.js`) use the same beat tracker (full DSP and scoring specification in [beat-recognition-design.md](beat-recognition-design.md)):

- **The synth stops** while an external source is active; otherwise the club would follow its own speaker.
- **Relative levels + per-bin spectral flux.** Four bands (50 Hz to 9 kHz, plus per-bin positive dB rises down to 40 Hz) track transients even on heavily brickwall-compressed (`-6 LUFS`) YouTube or Spotify masters where overall band levels barely dip between kicks.
- **Tempo** (`75`–`170` BPM) is the interval that repeats over four beats and has a loud hit under every beat. It must be found twice in a row. Very fast or slow music may be followed at half or double tempo.
- **Two-second lookahead on shared tabs.** `tab-audio.js` delays audio and video by `2 s` so both arrive together, while `BeatListener` analyzes the un-delayed stream `2 s` ahead and projects its locked phase directly onto the audio timestamp currently reaching the speakers.
- **The beat never jumps back.** Corrections only stretch or shorten the current beat.
- **No clear beat** (speech, noise, silence): the lights keep the last steady tempo, and tapping Beat answers "Listening for the beat..." until the first tempo lock.
- **Privacy:** microphone sound is never recorded, played back or sent, and the microphone closes when the page is hidden.
