#!/bin/bash
# Fails when the app cannot start, e.g. because macOS refuses to load Sparkle.framework.
set -euo pipefail

"$1/Contents/MacOS/DockPlus" &
pid=$!
sleep 10
if ! kill -0 "$pid" 2>/dev/null; then
    echo "error: DockPlus exited during launch" >&2
    exit 1
fi
kill "$pid"
echo "DockPlus launches"
