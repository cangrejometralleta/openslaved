#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$ROOT_DIR/dist/godot-web"
PORT="${PORT:-4174}"

check_web_export() {
  if [ ! -f "$OUT_DIR/index.html" ]; then
    echo "Missing $OUT_DIR/index.html. Run godot/build.sh first." >&2
    exit 1
  fi
}

find_python_binary() {
  if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN="python3"
  elif command -v python >/dev/null 2>&1; then
    PYTHON_BIN="python"
  else
    echo "Missing python3/python to serve $OUT_DIR." >&2
    exit 1
  fi
}

serve_web_export() {
  echo "Serving OpenSlaved (Godot Web) at http://127.0.0.1:$PORT"
  "$PYTHON_BIN" -m http.server "$PORT" --bind 127.0.0.1 --directory "$OUT_DIR"
}

check_web_export
find_python_binary
serve_web_export
