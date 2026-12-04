#!/usr/bin/env bash
# The dev TUI: skills, tools, tests, ways to start the game and asset scripts
# on one screen. Run it from anywhere inside the project:
#
#     tools/dev.sh
#
# It builds tools/devtui when its sources are newer than the binary. Needs Go
# (https://go.dev/dl); what it lists is in tools/devtui/catalog.toml.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/tools/devtui"
bin="$src/bin/devtui"
export PATH="$HOME/.local/go/bin:$PATH"

if [ ! -x "$bin" ] || [ -n "$(find "$src" -name '*.go' -newer "$bin" -print -quit)" ] \
    || [ "$src/go.mod" -nt "$bin" ]; then
  if ! command -v go >/dev/null; then
    echo "Go is not installed (looked on PATH and in ~/.local/go)." >&2
    exit 1
  fi
  echo "Building the dev TUI..."
  # -buildvcs=false: Go would ask WSL's git for the state of this checkout,
  # which takes minutes on a Windows drive.
  (cd "$src" && go build -buildvcs=false -o "$bin" .)
fi
exec "$bin" -root "$root" "$@"
