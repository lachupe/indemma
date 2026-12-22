# 0183 — No build writes the checkout; every file a run makes lives in the user folder
Status: accepted, revised in part by 0529
Date: 2026-11-30   Decided by: the user via the coordinator
Tags: release, architecture   Tickets: FEAT.418, FEAT.421

## The user's words
Relayed by the coordinator (not verbatim), 2026-11-29: no build writes the checkout, the user's own builds included;
captures and map-edit requests go to the Cloudflare Worker; layout editor files, profiles, client configs and logs go
to user://; DataRoot is removed entirely. 2026-11-30 01:05: the layout editor's files go to each machine's own folders.

## Context
`DataRoot` (`src/runtime/core/data_root.gd`, `--data-root=` / `MUME3D_DATA_ROOT`) let a build read and write
`res://data/...` as a checkout's `data/` folder, so that edits, live captures, zone-scout records and play stores of a
release landed in the git checkout. It came from the user's rule of 2026-10-03: "Make sure followup releases all
reference the same data, so that edits, captures etc all end up in the same, commitable place." That rule was never
an ADR; it lived in data_root.gd's header. Since then play knowledge arrives as reviewed updates over the Worker
(ADR 0175), releases are packs that are never written (ADR 0177, 0179), and the release build passes no data root.

## Decision
- No build writes the checkout, a release and a run from the checkout alike. What the game ships under `res://` is
  read only; every file a run makes is this machine's own, under `user://`.
- `DataRoot`, `--data-root=` and `MUME3D_DATA_ROOT` are gone. The game's own overlay path has one home,
  `OverlaySchema.GAME_OVERLAY` (`res://data/world_overlay.json`), a shipped read-only layer (0529: the file the
  game's prop editor opens by default; no layer of the bake).
- The props editor still edits the overlay; a save of a project file goes to `user://overlays/<name>`
  (`OverlayDocument.save_target()`), which is then the open overlay. The geometry editor was retired before (FEAT.364).
- Live captures and map-edit requests reach the project only through the Worker: map-edit requests already do
  (FEAT.280); captures stay in `user://captures` until FEAT.421 sends them.
- This supersedes the rule of 2026-10-03 quoted above.
- It corrects ADR 0177's Consequences line, which said `DataRoot` is retired "once the pack build exists": it is
  retired entirely, not only for releases.

Where each kind of file lands (`user://`):

| Kind | Path |
|---|---|
| Live captures (live/, status.json) | `user://captures` |
| Zone-scout records | `user://scout/<zone>.jsonl` |
| Props editor saves, crash recovery | `user://overlays/<name>.json`, `user://overlay-recovery.json` |
| Play stores (mobs, items, exits) | `user://play/<store>.json` (ADR 0175) |
| Zone models learned | `user://zone_models.json` |
| Profiles, key bindings | `user://profiles`, `user://` (InputProfile) |
| Client settings | `user://map-loader.json`, `user://renderer.cfg` and the other `user://*.cfg` |
| Logs | `user://logs` |
| Finds and requests outbox, sent ids | `user://share` |
| Updated packs | `user://` (ADR 0179) |

In a release the user folder is `mume3d` (`config/custom_user_dir_name`, tools/release/build.sh): on Linux
`~/.local/share/mume3d/`, on Windows `%APPDATA%\mume3d\`. A run from the checkout uses Godot's default
`app_userdata` folder for the project's name (tests use their own, run.sh).

## Why
Two ways for a file to reach the project, a commit from whatever checkout a build was pointed at and a reviewed
update, would stand side by side; and a build writing a git checkout that other sessions land in breaks their work.
Each machine keeps its own files; what the project should keep arrives through the Worker and a review.

## Consequences
- tools/room_scout.py and tools/capture_review.py read the user folder (`capture_review.user_folder()`).
- The tracked `data/captures/.gdignore` and the never-shipped `data/captures/**` line in tools/release/packs.json
  only guard old local folders; no code writes there.
- Sending captures to the Worker: FEAT.421 (endpoint in services/requests-worker, deployed by the user, sent-ids
  kind "capture").

## Sources
FEAT.418; FEAT.421; docs/current/plan-release-build-2026-11.md; ADR 0175, 0177, 0179; the coordinator's notes,
2026-11-29 and 2026-11-30.
