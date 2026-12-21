# 0188 — mume3d-libs holds the MMapper libraries; the core's Godot wrapper is mumecore_godot
Status: superseded by 0470
Date: 2026-11-30   Decided by: the user
Tags: mmapper, native, repositories   Tickets: FEAT.423, FEAT.427

## The user's words
2026-11-30, to the Release build session: extract the parser and frontend additions "so that there is a single
place where the protocol and text definitions are standing", used by both the MMapper build for mume3d and the core;
"Use mume3d-libs for repo"; the libraries' names "start with 'mume'". Asked where mumecore should live (stay an MMapper
branch, or move): "Move into mume3d-libs". All the MMapper-side libraries "should stay in mume3d-libs". The game's
wrapper: "I dont like double use of the name", chose `mumecore_godot`. mume3d's own optimisation libraries "are part of
mume3d".

## Context
ADR 0170 put MMapper's headless core into the game. Its code lived as MMapper's branch `exp/core-backend`, while the
GUI mapper for mume3d (MMapper's `mume3d` branch) kept its own copies of the same parser and protocol additions; every
change was merged by hand between the two, and they drifted. The GDExtension over the core was called `mume_core`
(class `MumeCore`), next to the core library's own name `mumecore`.

## Decision
- The public repository `lachupe/mume3d-libs` (GPL-2.0-or-later, as the code comes from MMapper) holds four
  libraries: `mumetext` (MUME's lines read into values), `mumeproto` (the frontend protocol's messages), `mumesync`
  (the position sync, FEAT.414) and `mumecore` (MMapper's core without GUI, I/O or threads, ADR 0170). It is public so
  that the public MMapper fork, which includes it as a submodule, builds for anyone.
- `mumecore` leaves MMapper: `exp/core-backend` is frozen once mume3d builds the core from mume3d-libs. MMapper's own
  fixes that matter to the core are carried over by hand; mume3d-libs names the MMapper commit the core was taken from.
- The GUI mapper (MMapper `mume3d`) takes `mumetext` and `mumeproto` from the submodule and keeps only its adapters and
  its WebSocket server.
- mume3d's own GDExtensions stay in mume3d's `native/`: `band_body`, `gags`, `tracy`, and the core's wrapper, renamed
  `mumecore_godot` (`libmumecore_godot`, class `MumeCoreGodot`, FEAT.427).
- A release still ships one core library: the wrapper links mumecore (and with it mumetext, mumeproto, mumesync)
  statically; no pack or manifest changes.

## Why
One copy of every game line and message, used by both builds; a repository anyone can build MMapper against; names that
say which library is which.

## Consequences
- tools/native_libs.py, tools/build_native.sh and tools/release/native.sh take the core from mume3d-libs (FEAT.423).
- land.sh's MMapper line in task records names mume3d-libs where a change lives only there (FEAT.423 step 6).
- Upstream MMapper changes no longer reach the core by a merge; the GUI mapper still merges upstream as before.
