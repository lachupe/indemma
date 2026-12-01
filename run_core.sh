#!/usr/bin/env bash
# The game with MMapper's core built in (ADR 0170): ./run.sh with --link=embedded, every other argument passed on.
# The core connects to MUME itself (mume.org 4242, TLS); no MMapper program is needed. MUME's address after `--`:
#   ./run_core.sh -- --mume-host=HOST --mume-port=PORT [--mume-insecure]
# Without native/bin/libmumecore_godot.so this says so and stops: it never falls back to the WebSocket (./run.sh does that,
# to a separate MMapper at --mmapper=ws://127.0.0.1:4243). docs/current/session-and-protocol.md, "Two transports".
set -euo pipefail
cd "$(dirname "$0")"
library=native/bin/libmumecore_godot.so
if [[ ! -f "$library" ]]; then
  echo "run_core.sh: $library is missing, so the built-in MMapper core cannot run." >&2
  echo "  Build it: tools/build_native.sh --only=mumecore_godot (needs the indemma-libs checkout beside this one)," >&2
  echo "  or tools/worktree_setup.sh in a worktree; or play through a separate MMapper with ./run.sh." >&2
  exit 1
fi
for argument in "$@"; do
  if [[ "$argument" == -- ]]; then
    exec ./run.sh "$@" --link=embedded
  fi
done
exec ./run.sh "$@" -- --link=embedded
