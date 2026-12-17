# 0179 — Updated packs live in the player's data folder; the installed game is never written, and a new engine is a new download
Status: accepted; narrowed by 0207 for launcher installs (the launcher writes its install folder and installs a new engine)
Date: 2026-11-29   Decided by: the user via the coordinator (the default, which the coordinator told the user)
Tags: release, architecture   Tickets: FEAT.418

## The user's words
Not asked explicitly; the coordinator took the plan's default on 2026-11-29 and told the user.

## Context
Windows installs in folders the game may not write (Program Files), and changing a signed macOS `.app` breaks its
signature. The executable and its native libraries cannot replace themselves while running.

## Decision
- The release ships its packs in `packs/` beside the executable, and its code pack as `<executable>.pck`.
- A later updater writes new packs and their manifest only to `user://packs/`. At start, PackLoader reads both
  manifests and takes, pack by pack, the user copy when it exists, its format is accepted by the code and its size
  matches. It then loads the packs in a fixed order (code, playdata, world, assets) and writes one start-log line
  naming them.
- The engine pack (executable and native libraries: a Godot upgrade, a new MMapper core) is not updated this way: a
  new engine means downloading the game again.
- No manifest (a repo checkout) means PackLoader does nothing.

## Why
The plan's reasons above; the user did not add one.

## Consequences
- The updater itself (download, verify, swap) is later work, outside FEAT.418. R7 proves the layout by hand: a new
  `playdata` pack in `user://packs/` is picked up with the other packs untouched.
- user:// keeps settings, play overlays, logs and caches as today, and gains `packs/`.

## Sources
FEAT.418; docs/current/plan-release-build-2026-11.md; ADR 0177.
