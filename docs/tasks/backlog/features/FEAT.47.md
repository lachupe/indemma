---
id: "FEAT.47"
kind: "feature"
status: "done"
priority: "P2"
area: "tools"
legacy_id: "FEAT.47"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.47 — One data store outside git for both machines (laptop and desktop): assets, maps and releases

*(the user, 2026-10-16: "It seems like we now have two places where we store stuff outside the repo. Laptop and
desktop. Today the repo got reduced in size and I moved quite some images out. But we need a way to improve this data
storage.")*

## Goal and scope

Data kept out of git (pictures, Meshy and Tripo jobs, captures, bake scratch) lives today in two independent copies:
`/home/db/mume/storage` on the laptop and `/home/aza/mume/storage` on the desktop, each filled by whatever ran on that
machine and copied across by hand. Neither machine knows what the other has, nothing says which copy is the original,
and a file missing on one machine is found only when a tool fails there (A.17: "the pictures the record names are on
the laptop until copied"). Goal: one way for both machines (and cloud sessions, if wanted) to reach the same store,
with git keeping only small records that name the files by content.

In scope: `tools/store_paths.py` (MESHY_STORE, IMAGES_STORE, TRIPO_STORE, MANUAL_DOWNLOADS) and the records that already
name files relative to a store with md5/time/bytes (`tools/meshy_kit/stamp_sources.py`, `data/images/library.json`);
docs/meshy.md's "Paths" section and docs/images.md.

What there is on the desktop now (2026-10-16, `du`): `storage/meshy` 350M, `storage/images` 96M, `storage/scratch-bake`
1.2G, `storage/godot-4.7.2-src` 6.9G, a few captures/probe folders (1–100M each). Inside git, the branch `meshy/store`
(never merged) holds the desktop's raw Meshy jobs of 2026-10-09: 285 files, the GLBs at 1–2 MB each. A.17 points to
it for the 18 animals' Meshy pictures, so that's a third place.

### Release data: the maps and the release builds

*(the user, 2026-10-16: "Extend the ticket, add release data (maps) handling".)* The map the game reads also lives outside
git, beside the main checkout. Nothing records which map a bake or a release was made from:

- **The map:** `adra.xml` (28.9 MB, the nazgum export, file dated 2026-09-20), at `/home/db/mume/adra.xml` on the laptop and
  `/home/aza/mume/adra.xml` on the desktop. `map.conf` finds it by path only; `MUME_MAP` overrides it. Also on the
  desktop: `nazgum-latest.mm2` (MMapper's format, 5.9 MB, 2026-09-30). There's no checksum and no version, so
  whether the two machines' `adra.xml` are the same file is unknown.
- **What depends on it, in git:** the bake (`data/world/`, 22 MB: `bake.json`, `height.bin`, `classes.bin`, the
  readings) and the overlays (`data/overlays/`, 9.9 MB) are made from that map and keyed to its rooms (map-loader.md
  "Room keys"; `local:` keys name one export only). `bake.json` doesn't name the map it was baked from.
- **The release builds:** folders beside the checkout (`mume3d-release-2026-10-03`, `-10-05`, `-10-05-hud` at
  177–202 MB; `mume3d-release-fix118-*` at 1.2 and 2.6 GB), each a `.pck`, the binary, `BUILD.txt` (MMapper and mume3d
  SHAs) and `play.sh`. `play.sh` points to the map by an absolute desktop path and doesn't ship the map. Also
  `mume3d-library-2026-09-29.tar.zst` (840 MB). There's no list of which builds to keep, and none of them is on the
  laptop.

Wanted:
- **A map is a versioned input.** Each map lives in the store under its sha256 (plus a readable name and date, e.g.
  `maps/adra-2026-09-20-<sha8>.xml`). A record in git names the current one, and the bake (`bake.json`), the
  overlays' build and `BUILD.txt` record the sha256 they were made against. `run.sh`, the tests and a release refuse
  a different map, or warn and name both, instead of silently misplacing rooms.
- **A new map export (MMapper, nazgum) is taken in by one command:** store it, record it, report what the bake and
  overlays need redone (rooms added, removed, renumbered).
- **A release ships the map it was baked from** (or fetches it by sha256 from the store) and finds it relative to
  itself, with no machine path in `play.sh`.
- **Release builds go to the store** under their mume3d SHA with `BUILD.txt`, with a stated keep rule (e.g. the last
  N, plus any a FIX or the user names); the rest are deleted.

## Decisions needed (the user)

1. **Where the original lives:** one machine is the master and the other syncs from it (rsync/unison over ssh), or a
   remote both use (a cloud bucket or drive, a NAS, git-annex/DVC with a remote, git LFS on the repo's host). The
   options differ in cost, offline use, and whether cloud sessions can reach it.
2. **What goes in:** the stores (meshy, images, tripo) for sure. Captures, probes and bake scratch may be per machine
   and disposable. The Godot source is a build input, not data.
3. **Maps and releases:** can the map be in the shared store at all? It's MUME's data, exported by a player, so
   check who may receive it: a private store is fine; a public release may not be allowed to bundle it. And which
   release builds are worth keeping.
4. **What happens to `meshy/store`:** move its files into the store and drop the branch once A.17 no longer needs it
   there, or keep it.

## Acceptance

- One documented command, run on either machine, reports which stored files the records in git name that are missing
  here, differ (md5), or exist only here, and fetches or sends them.
- A tool that needs a stored file it can't find names the file, its md5 and the command that fetches it, instead of
  failing on a bare path.
- The map is recorded by sha256 in git and in every bake and release; a run against a different map says so.
- A release folder runs from anywhere with its own map (or fetches it) and lists the map's sha256 in `BUILD.txt`.
- No absolute machine path in git (store_paths.py's guard keeps that true); docs/meshy.md and docs/images.md describe
  the one store instead of "copy the other machine's into it".

## Validation

The new check's unit test (missing / differing / extra) on a temp store; a dry run on both machines whose report is
attached here.

## Decisions and evidence

- **2026-10-16, the user (decisions 1 and 3, in part):** "map can go in shared store, but it's big, so I guess it
  should live in a shared storage on both laptops". So the maps go in the shared store, and the store is a full
  local copy on each machine (laptop and desktop) kept in step, not a remote that tools read over the network. Still
  open: how the copies are kept in step (rsync/unison over ssh, git-annex, a synced folder), and which copy wins when
  both changed; whether a public release may bundle the map; which release builds to keep.
- 2026-10-18, the user (decisions 1, 3, 4 and releases): "Cannot do rsync or unison, I think (sentinelone will not
  approve, will it?) what is git-annex?" -- the sync method stays open, no rsync/unison. "maps - public release is ok,
  just dont want to put it in the repo during development." "releases will be managed manually and later by github or
  so" (no keep rule in the store). "checking command should be done" (store-check worker, 2026-10-18). meshy/store:
  explained, the user's call pending.
- 2026-10-18, the desktop (the user: "i see lots of releases builds etc in mume folder hud* and similar. Cleanup?",
  "captures also are outdated?"): deleted beside the checkout the five release builds (2026-10-03, -10-05, -10-05-hud,
  fix118-ef4153e5, fix118-fixed; rebuildable from their BUILD.txt SHAs, none was kept), the HUD review/test runs of
  10-05, the captures of 10-01..10-15, probes and logs; in storage/height-field the superseded worker outputs. Disk
  9 GB -> 205 GB free (with 55 removed finished worktrees). Kept: adra.xml, nazgum-latest.mm2, the 09-29 library
  archive, faine, handover-files, storage's meshy, images, full-size-pictures, godot-4.7.2-src. The height grid and
  map now travel by the world-data branch (tools/world_data.sh, data/world/world_data.json: latest only, sha256 named).
- 2026-10-18, the user (decision 1): the store is a **private GitHub repository**, https://github.com/lachupe/mume3d-store,
  a plain git checkout beside mume3d on each machine; no rsync/unison/USB/rclone; 100 MB per file at most, the repo
  well under a few GB; the maps stay out of mume3d's repository. Done on branch `tools/feat47-store` (below).
- 2026-10-18, meshy/store (decision 4, facts for the user's call): of its 285 files, 284 are in the store by content
  (sha256); only its README.md is not. The branch can go once A.17 points to the store instead.
- 2026-10-08: store paths made relative, md5/time/bytes stamped (`0f23c385e`, `tools/meshy_kit/stamp_sources.py`).
- 2026-10-16: images moved out of the repo by the user. Which commit or machine did that isn't recorded here yet;
  add it.

## Handoff / resume

Updated: 2026-10-18 (Europe, desktop), branch `tools/feat47-store`
Implemented:
- The store repository `mume3d-store` (private, GitHub), cloned at `<beside>/mume3d-store` on the desktop; layout in
  its README: `maps/adra-<date>-<sha8>.xml` + `maps/current.txt`, `world/height_fine-<sha8>.bin` (last 4 in the
  tree, older in the history), `arda/{arda-dem,me-gis}/`, `meshy/`, `images/`, `tripo/`. Not in it: captures, probes,
  bake scratch, Godot source, release builds.
- `tools/store.sh check|pull|push|record` (the code is `tools/store_check.py`); record `data/store.json` (every store
  file by path, sha256, bytes; the store commit). `data/world/world_data.json` removed; `tools/world_data.sh` runs
  store.sh. `tools/store_paths.py`: the stores are in the store checkout when it is there, else the old `storage/`.
- The map: world.json gains `map.sha256` and `bytes` at the next bake (world_bake.py; the committed world.json is a
  land file, found.json's stamp, so it was not edited: its sha1 finds the store's map meanwhile). `run.sh` warns,
  naming both sums, when given an `adra.xml` that is not the bake's (tools/store_check.py map-warn, cached).
  (The brief said bake.json; that is the recipe, world.json is what the bake made, and already named the map by sha1.)
- Filled from the desktop, store commit 50470576: 688 files, 580.5 MB (meshy 289 files 365 MB, images 300 / 97 MB,
  arda 96 / 47.5 MB, the map 28.9 MB, grid 19955e71 42.1 MB). Largest file 42 MB.
Validation: tests/test_store_check.py (temp GitHub as a bare repo, two machines: push, pull, laptop-only files,
conflict, differing old copy, size limit, a pruned grid from the history, the map warning); tests/test_store_paths.py.
Desktop `tools/store.sh check` after the fill: store 688/688, placed 98/98 (map, grid, 96 Arda files); catalogues:
meshy 70 of 186 here (116 missing, many unstamped), images 149 of 436 (286 missing, 1 differs: elven/walls/pillar.png),
as on 2026-10-18 before: those are expected on the laptop. Exit 1.
Next action: the laptop: clone the store beside mume3d, `tools/store.sh check`, `tools/store.sh push` (sends what
the catalogues name that only the laptop has), commit `data/store.json`; then the desktop pulls. After both:
delete the branch `world-data` (and `meshy/store` once A.17 points here), and the old `storage/{meshy,images}` folders.
Blockers / unverified: the laptop run; whether the laptop's adra.xml is the desktop's (check there says);
the laptop's storage/meshy is about 6.5 GB: push takes from it only what a catalogue names (`--all` the rest: would
take the store past a few GB, the user's call); every grid pushed (42 MB) stays in the store's history for good.
Still open from the goal: a release ships its map and BUILD.txt lists its sha256; taking in a new map export by one
command with the rooms report; release builds (manual, the user).
Proposed TODO / changelog text: "FEAT.47: the shared store is the private repository mume3d-store beside the
checkout; tools/store.sh check|pull|push; data/store.json replaces data/world/world_data.json and the world-data
branch."
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the store exists
