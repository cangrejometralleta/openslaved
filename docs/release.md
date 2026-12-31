# Slave of Disco — Release Guide

The game is published in two places. Update both on the same day, so that nobody plays an old version.

| Place | How it updates |
| --- | --- |
| [GitHub Pages](https://cangrejometralleta.github.io/openslaved/) | Automatically, when `main` is pushed |
| [itch.io](https://cangrejo-metralleta.itch.io/slave-of-disco) | By hand, uploading a zip |

## 1. Build and test

Requires Godot 4.8+ with its Web export templates, and Node.js.

```sh
godot/build.sh
node tests/entry.cjs
node tests/collisions.cjs
node tests/beat-listener.cjs
```

`godot/build.sh` (`godot\build.cmd` on Windows) runs the core tests, exports the game to the repository root and copies the audio files there. Run it even if only `src/audio.js` changed: the root copy is the one players hear.

Then play it with `npm run dev`, at http://127.0.0.1:4173:

- [ ] The warning and both entry buttons appear.
- [ ] Sound starts on entry and gets muffled away from the dance floor.
- [ ] Gentle mode has no flashes.
- [ ] On a real phone: touch controls, microphone and gyro look work, and the music does not crackle.

## 2. Publish on GitHub Pages

1. Commit the source and the exported files together.
2. Push `main` and wait for the *pages build and deployment* run to finish.
3. Open the public page and reload with Ctrl+F5.

## 3. Publish on itch.io

Create the zip from the repository root, after the build:

```sh
python -c "
import os, zipfile
files = '''index.html index.js index.pck index.wasm index.audio.worklet.js
index.audio.position.worklet.js index.png index.icon.png index.apple-touch-icon.png
audio.js tab-audio.js audio-bridge.js motion-bridge.js beat-listener.js mic-audio.js'''.split()
os.makedirs('dist/itch', exist_ok=True)
with zipfile.ZipFile('dist/itch/slave-of-disco-web.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for name in files:
        z.write(name)
    z.write('LICENSE', 'LICENSE.txt')
    z.write('vendor/GODOT-LICENSE.txt', 'GODOT-LICENSE.txt')
"
```

If the build gains a new file, add it to this list. Both license files must stay in the zip.

Claude Code uploads through Chrome, using Claude in Chrome (see [the release rules](../.claude/rules/release.md)). On the itch.io edit page:

1. Upload the zip with the same name. It replaces the previous one.
2. Tick **This file will be played in the browser** again: the new file starts without it.
3. Save, open the public page and run the game.

Close any other edit tab without saving. An old tab can overwrite the page with old data.

The page texts and settings are in [itch-page.md](itch-page.md), and its cover and screenshots in [itch/](itch/). Change them there first, then on the site.

## 4. Before publishing new content

- Notes, drawings and code are original or have a license compatible with the GPL. Do not transcribe melodies from recordings.
- Third-party software is listed in the README with its license.
- The AI disclosure on itch.io and in the README still describes how the game was made.
