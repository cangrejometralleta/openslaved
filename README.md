# Slave of Disco

*An open source game inspired by Slave of God.*

An open, browser-based implementation inspired by **[Slave of God](https://www.increpare.com/game/slave-of-god.html)**, the 2012 game by increpare.

Slave of Disco (called OpenSlaved until December 2026, a name this repository keeps) explores the feeling of losing yourself in a nightclub: movement, music, flashing lights, and encounters with strangers. Its aim is to reinterpret that experience in a publicly available web project that people can inspect and develop further. This is an independent reinterpretation, not an official release or a direct port of the original game's Unity source.

The **Godot 4.8 Web (WebGL 2.0)** build is the default version served from the repository root and GitHub Pages. The original Three.js version is preserved at `legacy/index.html`.

**[Play in your browser](https://cangrejometralleta.github.io/openslaved/)** on a computer, phone or tablet. It is also **[on itch.io](https://cangrejo-metralleta.itch.io/slave-of-disco)**, where only sharing music from another browser tab is unavailable.

## The experience

Explore a 3D club with a dance floor, bar, DJ booth, restroom, and a smoking room where someone on the bench will share a cigarette. Move among low-poly angular dancers under unified risograph strobe chords, dance, order drinks, share them with the crowd, and interact with the room.

The club can move to three kinds of music:

- **Built-in soundtrack:** the default, a synthesized **135 BPM `F#` distorted acid** engine (`src/audio.js`) with an original bass riff, a maraca and a dirty, echoing lead. Its heavy sub-bass is inspired by *Slave of God*, and it is coupled dynamically to room distance, dancing energy, and intoxication (see [docs/audio-design.md](docs/audio-design.md) and [docs/visual-design.md](docs/visual-design.md)).
- **Another browser tab (computer):** press **Music source · M** to share its audio and video. The club follows the detected rhythm and shows the video, delayed by 2 seconds to stay in sync, on the dance floor and restroom screens.
- **The room around you (phone or tablet):** tap **Use microphone** and the club follows the music playing nearby. It works best with loud music and a clear beat, and takes a few seconds to find the tempo.

With no video to show, the screens display a black Eye of Horus over slowly drifting color. Strobe effects never alter what is on the screens.

**Flashing lights:** the strobe mode contains intense flashes. Choose gentle mode at entry or press **L** (**Lights** on a phone) to disable them during play.

## Controls

| Input | Action |
| --- | --- |
| WASD / arrow keys | Move |
| Shift | Run |
| Mouse / drag | Look around |
| J / R | Turn |
| Esc | Release the mouse |
| Space | Tap the rhythm |
| B | Toggle dancing |
| E / click | Interact (bar, crowd, smoking room, restroom) |
| Q | Sip your drink |
| X | Sit at the bar or stand up |
| M | Select or stop a shared music source |
| V | Toggle YouTube UI crop on the projection screen |
| L | Toggle gentle lighting |
| H | Toggle HUD chrome |

On phones and tablets, on-screen controls replace the keyboard:

| Touch | Action |
| --- | --- |
| Joystick (bottom left) | Walk; push further to run |
| Drag anywhere else | Look around |
| Dance, Interact, Beat, Drink, Sit, Lights | Same as B, E, Space, Q, X and L |
| Gyro look | Look around by moving the phone (shown when a motion sensor is available) |
| Use microphone | Silence the club music and follow the music playing around you |

The microphone sound is only analyzed on the phone. It is never recorded or sent, and the microphone turns off when you leave the page.

## Run locally

Serve the exported Godot Web build from the repository root:

```sh
git clone https://github.com/cangrejometralleta/openslaved.git
cd openslaved
npm run dev
```

Open **http://127.0.0.1:4173**. You can also serve it with Python via `godot/run.sh` (or `godot\run.cmd` on Windows).

To run the headless Godot core tests and rebuild the Web export at the repository root (requires **Godot 4.8+** and Web export templates):

```sh
godot/build.sh
```

On Windows:

```sh
godot\build.cmd
```

Debug builds skip the entry menu and its warning, and start directly with intense strobes.

To run the legacy Three.js checks:

```sh
node tests/collisions.cjs
node tests/entry.cjs
```

To check the microphone beat detector against simulated music, speech and noise:

```sh
node tests/beat-listener.cjs
```

## Project structure

- `index.html`, `index.js`, `index.pck`, `index.wasm` — exported Godot 4.8 Web build served by GitHub Pages.
- `audio.js`, `tab-audio.js`, `audio-bridge.js` — runtime Web Audio synth, tab capture, and clock-locked video bridge for the Web export.
- `motion-bridge.js` — phone motion sensor bridge for gyro look.
- `mic-audio.js`, `beat-listener.js` — phone microphone source and its beat detector.
- `godot/` — Godot 4.8 source project (`constants/`, `core/`, `providers/`, `scenes/`, `shaders/`, `tests/`, `web/`).
- `docs/game-design.md` — the experience, the rooms, the rules and the safety limits.
- `docs/visual-design.md` — risograph strobe art direction and shader architecture.
- `docs/audio-design.md` — spectral analysis and dynamic acid synth specification.
- `docs/beat-recognition-design.md` — external tab and microphone beat tracking, 2s lookahead sync, and latency calibration.
- `docs/release.md`, `docs/itch-page.md` — how to publish on GitHub Pages and itch.io, and the itch.io page texts.
- `src/audio.js`, `src/tab-audio.js` — canonical audio synth and tab-capture modules copied into the Web export by `godot/build.sh`.
- `legacy/index.html`, `src/engine.js`, `src/style.css`, `vendor/` — legacy Three.js web version.
- `scripts/dev-server.cjs` — local static server with `.wasm` MIME support and live reload.
- `tests/` — microphone beat detector checks, plus legacy Three.js movement, collision, character, and entry checks.

GitHub Pages publishes the site from the root of `main` when changes are pushed.

## Credits and licensing

The original **Slave of God** is by **increpare**. Visit its [official page](https://www.increpare.com/game/slave-of-god.html) for the original game and source code.

The look and sound of Slave of Disco were inspired by videos of that game; no code or assets were taken from it. Generative AI was used to help create the code, visuals, sound and texts.

Copyright (C) 2026 Cangrejo Metralleta. This project is free software under the [GNU General Public License](LICENSE), version 3 or any later version. You may use, change and share it, as long as you share your versions under the same terms. It comes with no warranty.

Bundled third-party software keeps its own license:

- **Godot Engine**, in the Web build: [MIT](vendor/GODOT-LICENSE.txt). Its own components are listed at [godotengine.org/license](https://godotengine.org/license).
- **Three.js**, in the legacy version: [MIT](vendor/THREE-LICENSE.txt).
