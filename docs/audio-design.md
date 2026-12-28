# Slave of Disco — Dynamic Acid Audio Design

## 1. Reference Analysis (*Slave of God* Dance-Floor Capture)

Sampled via a 6-second Web Audio `AnalyserNode` (`fftSize = 4096`, `48 kHz`, `221` frames) across the main dance-floor gameplay section (`1:25`–`1:31`):

| Metric | Measured Value | Design Implication |
| --- | --- | --- |
| **Tempo** | `135.0 BPM` (`0.445s` median kick interval) | Driving club pace with heavy 2-beat downbeat accents |
| **Key & Root** | `F# minor / chromatic acid` (`F#1 = 46.25 Hz`, `F#2 = 92.50 Hz`) | Sub-octave drops to `F#1` paired with snarling `F#2` root |
| **Riff Degrees** | `F#2 (93 Hz)`, `C#2 (70 Hz)`, `G#2 (105 Hz)`, `A#1 (58 Hz)`, `E2 (82 Hz)`, `F#1 (47 Hz)`, `F#3 (185 Hz)` | Heavy accented 5th (`C#2`) & flat-7th (`E2`) hits with `A#1` chromatic slides |
| **303 Filter Sweep** | `P10 = 703 Hz`, `Median = 1066 Hz`, `P90 = 1570 Hz`, `Spikes = 1758–3450 Hz` | Mid-focused throat resonance that pierces above `3 kHz` only on accents |
| **Sub-Bass (`35–90 Hz`)** | `59.7%` of total energy | Massive sub-octave foundation (`+5.5 dB` shelf below `105 Hz`) |
| **Kick / Mid-Bass (`90–280 Hz`)** | `30.4%` of total energy (`90.1%` below `280 Hz`) | Overdriven, chest-thumping industrial 909 kick |
| **Acid Throat (`600–3200 Hz`)** | `9.0%` of total energy | Cascaded 24 dB/oct resonant ladder + `1150 Hz` peaking formant |
| **Highs (`3200–10000 Hz`)** | `0.9%` of total energy | Steep `3350 Hz` PA cabinet rolloff — zero brittle EDM hi-hat fizz |
| **Crest Factor** | `2.80` average, collapsing to `1.97–2.18` on hits | Asymmetric diode wave-folding + brickwall master bus soft-clipping |

### Core 16-Step Riff Skeleton (Offsets in Semitones from `F#1 = 46.25 Hz`)

```text
Step:   01   02   03   04   05   06   07   08   09   10   11   12   13   14   15   16
Note:   F#2  C#2  F#1  F#2  G#2  A#1  E2   F#1  F#2  C#2  E2   F#3  F#2  A#1  C#2  E2
Semi:  [ 12,   7,   0,  12,  14,   4,  10,   0,  12,   7,  10,  24,  12,   4,   7,  10 ]
Artic:  ACC  ACC   -   SLD   -   SLD  ACC   -   ACC  ACC  SLD  ACC   -   SLD   -    -
```

---

## 2. Synthesis Topology (`src/audio.js`)

```mermaid
flowchart LR
    SAW["Sawtooth (F#2..F#3)"] --> LPF1["LPF A (Q 14-21)"]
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
    LIM --> ROOM["Dynamic Room-Distance Muffle"]
```

---

## 3. Dynamic Gameplay Coupling (`audio_provider.gd` -> `audio-bridge.js` -> `src/audio.js`)

The default synthesizer is continuously driven by live club state rather than playing a static loop:

1. **Spatial Concrete Muffling (`roomDistance`: `0.0 → 1.0`)**:
   - On the dance floor (`0.0`), the PA cabinet runs wide open (`3350 Hz` post-fuzz cabinet).
   - Stepping into the entrance hall, smoking room, or restroom (`1.0`) sweeps `createRoomSound` exponentially down to **`460 Hz`** and attenuates gain by `78%`, leaving only the muffled sub-bass throb through the walls.
2. **Rhythm Combo & Dancing Energy (`energy`: `0.0 → 1.0`)**:
   - Tapping `Space` in time (`x1` → `x4` combo) and dancing (`B`) raises `energy`, pushing the dual-filter 303 cutoff ceiling from a dark `1050 Hz` growl up to `3450 Hz` piercing acid screams, tightening filter Q, and triggering off-beat ghost kicks and detuned dual-saw rave stabs.
3. **Intoxication / Tipsiness Warp (`tipsiness`: `0.0 → 1.0`)**:
   - Sipping drinks (`Q`) warps auditory perception: introduces slow pitch drift/slur on acid slides (`+45ms` glide + pitch micro-wobble), boosts wet bandpass echo feedback (`0.30 → 0.52`), and narrows the PA cabinet (`3350 Hz → 2250 Hz`) for a thick, head-swimming club haze.
   - Drinking water or using the toilet in the restroom clears `tipsiness` and restores razor-sharp transient focus.
4. **Social Resonance (`resonate()`)**:
   - Ordering a glass at the bar, sharing a drink with a dancer, or lighting a cigarette in the smoking room spikes resonance to `1.0` and fires a spatialized distorted `F#` acid stab.

---

## 4. Microphone Source (`mic-audio.js` -> `beat-listener.js`)

Phones cannot share a browser tab, so they can follow the music in the room:

- **The synth stops** while the microphone is open; otherwise the club would follow its own speaker.
- **Relative levels only.** Four bands (50 Hz to 9 kHz) are compared with their own recent quietest and loudest moments, so room volume and weak phone bass matter less.
- **Tempo** (`75`–`170` BPM) is the interval that repeats over four beats and has a loud hit under every beat. It must be found twice in a row, about five seconds after listening starts. Very fast or slow music may be followed at half or double tempo.
- **The beat never jumps back.** Corrections only stretch or shorten the current beat.
- **No clear beat** (speech, noise, silence): the lights keep the last steady tempo, and tapping Beat answers "Listening for the beat...".
- **No delay.** The two-second buffer used for shared tabs only exists to match their video.
- **Privacy:** nothing is recorded, played back or sent. The microphone closes when the page is hidden.
