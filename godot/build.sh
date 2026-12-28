#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_DIR="$ROOT_DIR/godot"
OUT_DIR="$ROOT_DIR"
GODOT_BIN="${GODOT_BIN:-}"

check_godot_binary() {
  if [ -n "$GODOT_BIN" ] && command -v "$GODOT_BIN" >/dev/null 2>&1; then
    return
  fi
  if command -v godot_console >/dev/null 2>&1; then
    GODOT_BIN="godot_console"
    return
  fi
  if command -v godot >/dev/null 2>&1; then
    GODOT_BIN="godot"
    return
  fi
  echo "Missing Godot 4.3+ binary. Install Godot or set GODOT_BIN." >&2
  exit 1
}

import_godot_project() {
  "$GODOT_BIN" --headless --path "$GODOT_DIR" --import
}

run_core_tests() {
  "$GODOT_BIN" --headless --path "$GODOT_DIR" --script res://tests/run_tests.gd
}

export_web_build() {
  mkdir -p "$OUT_DIR"
  "$GODOT_BIN" --headless --path "$GODOT_DIR" --export-release "Web" "$OUT_DIR/index.html"
}

copy_audio_bridge() {
  cp "$ROOT_DIR/src/audio.js" "$OUT_DIR/audio.js"
  cp "$ROOT_DIR/src/tab-audio.js" "$OUT_DIR/tab-audio.js"
  cp "$GODOT_DIR/web/audio-bridge.js" "$OUT_DIR/audio-bridge.js"
  cp "$GODOT_DIR/web/motion-bridge.js" "$OUT_DIR/motion-bridge.js"
  cp "$GODOT_DIR/web/beat-listener.js" "$OUT_DIR/beat-listener.js"
  cp "$GODOT_DIR/web/mic-audio.js" "$OUT_DIR/mic-audio.js"
}

check_godot_binary
import_godot_project
run_core_tests
export_web_build
copy_audio_bridge
echo "Exported Godot Web build to $OUT_DIR"
