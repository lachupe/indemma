# 0177 — A release is a set of versioned packs listed in one manifest; a pack owns files, and only the engine is per platform
Status: superseded by 0474
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: release, architecture, tooling   Tickets: FEAT.418

## The user's words
The task, relayed by the coordinator on 2026-11-29 (not verbatim): build a release for Linux, Windows and macOS, and
split its data (engine and executables, game code, the baked world, models, textures, mobs and items data, the native
MMapper core per platform) so that adding an updater later is easy: small separate packs with versions, one manifest,
one pack updated without the others. On the download size:
> We will see how the updates idea works out

## Context
A Godot export writes everything into one `.pck`. The R1 spike (docs/current/plan-release-build-2026-11.md, "R1
results") showed that separately exported packs load and resolve each other by path and uid, but that every exported
pack carries `project.binary`, `.godot/uid_cache.bin` and `.godot/global_script_class_cache.cfg`, and that a later load
replaces those files in `res://`.

## Decision
- A release is these packs (tools/release/packs.json): `engine` (executable and native libraries, the only pack built
  per platform), `code`, `playdata` (`data/items/items.json`, `data/mobs/mobs.json`, `data/world/exits.json`: what
  reviewed updates replace, FEAT.417/ADR 0175), `world` (the bake's output, the map it is made from, the overlays), one
  pack per store asset pack, and `emaceart`.
- A pack owns files. Every shipped file is in exactly one pack. `code` takes whatever no other pack names, and
  `never` lists what no release ships (bake, tools, tests, studies). `tools/release/packs.py check` holds the rules,
  and tests/test_release_packs.py runs it.
- Non-code packs hold no scripts, and no script `preload()`s a file another pack owns. The writer leaves
  `project.binary` and the uid and class caches out of every pack but `code`.
- A pack's version is `"<pack>-YYYY.MM.DD-n"`. It is opaque: only the manifest says which is current. Each pack has
  an integer `format`, raised only when the code that reads it changes incompatibly. `code.accepts` lists the formats
  the code reads and always names `world` and `playdata`.
- One `packs/manifest.json` per platform lists every pack with version, format, file, size and sha256. The three
  platforms' manifests differ only in the engine entry.
- The packer stamps `"version"` into the three play files. The tracked files on main carry none, the client reads
  "dev" when it is missing, and overlays and update records carry `"base_version"` (agreed with UI fixes, FEAT.417).
- No smaller texture set for now. The split keeps room to add one later as one more pack.

## Why
An updater can then fetch one small pack (a reviewed play-data update, one store pack's new models) without the rest,
and refuse a pack the installed code cannot read. Store packs map one to one onto release packs, so a model push is
one pack update.

## Consequences
- tools/make_release.sh and `DataRoot` (a release writing play data back into the checkout) are retired once the
  pack build exists (R4), so that two release paths never stand side by side.
- A repo checkout has no manifest and behaves as today: run.sh, tests and the bake are unchanged.
- Refined by 0178 (where each platform is built) and 0179 (where updates are written).

## Sources
FEAT.418; docs/current/plan-release-build-2026-11.md; tools/release/packs.json; the coordinator's notes, 2026-11-29.
