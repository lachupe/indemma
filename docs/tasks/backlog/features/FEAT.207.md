---
id: "FEAT.207"
kind: "feature"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
---

# FEAT.207 — The land bake re-bakes only what an edit reaches: a hand edit's impact assessed per place, not the whole map
## Goal and scope

The user, 2026-11-07: "Impact needs to be adaptively assessed. One room added somewhere on the edge does not change entire
map. One change in height possibly affects some rooms around, but it should not affect the whole map."

Today bake/stale.py and the release's incremental start (FEAT.163) work per stage: any change to a hand layer
(heights_hand.json, layout_hand.json, land_hand.json, found.json) makes stage 1, the land of the whole map, start `full`
(772 s in the second landing of 2026-11-07, 638 s quiet), and every landing package carries map edits. Stage 2 then also ran
`full` because the package bakes ran in fresh worktrees (outputs missing: corridors.bin, sides.json, ...).

Wanted: a changed hand entry is held against the kept bake by WHAT it reaches: the rooms it names, their neighbours within
the reach of the solve (ring, slope, the hand statements that name them), the tiles under them. Only those tiles/regions are
solved again on the kept land; the rest keeps its kept output. A change whose reach cannot be bounded (a knob, the code,
the map) stays `full`. Owned paths: bake/stale.py, bake/manifest.py, bake/release.sh, the land solve (bake/room_heights.py,
bake/coarse_bodies.py, bake/hill_country.py), tools/world_bake.py --from-stage.

## Acceptance

- One hand height or one room line changed: the land stage solves only the tiles it reaches, in well under a minute on arch.
- The result equals a full bake's within the verify's tolerances (the hand statements, bridges, ways) on the touched area;
  outside it, byte-equal to the kept bake.
- stale.py says the reach it planned (rooms, tiles) in one line, so a landing log shows why it baked what it baked.

## Validation

A kept release, one hand edit, the incremental bake against a full bake of the same tree: the verify holds on both, the
diff is confined to the reported tiles. tests/test_stale*.py for the reach computation.

## Decisions and evidence

- Logs: arch:~/mume/storage-notes/second-1107/release.log and pkg3-1107/release.log ("stage 1 starts: full (stale from read:
  ... data/overlays/heights_hand.json; data/overlays/layout_hand.json ...)").
- Related: land.sh decides now whether a landing needs a bake at all (fix/packages-first, 2026-11-07); this ticket makes the
  bake it needs small. P1.8 (land shapes) owns the land solve.

- 2026-11-09, the user (via the coordinator, answering FEAT.217's plan): a hand door edit re-bakes the touched doors at once,
  so the editor shows the baked look. That needs step 3 (the quick re-bake), which the user now wants for door edits. Scheduled
  right after FEAT.217 lands, as a bake job for P2.2.

## 3d: door re-bake (2026-11-09, branch feat/207-door-rebake)

The user's answer (FEAT.217's plan §7a): a hand door edit in the map editor re-bakes the touched doors at once, so the editor shows
the baked look and never a client guess. This is the one slice of step 3 built first; 3a-3c (land windows) stay parked.

Built:
- Rooms mode of the edge bake: `bake/steps/bake_edges.gd -- --map=M --rooms=ID,ID --out=PATCH.json [--overlay=FILE] [--base=EDGES.gz]`
  builds the door and edge records of the faces touching those rooms only (`EdgeTable.patch()`, the same EdgeWays/EdgeTable/KitFace
  code as the full bake; `EdgeTable.touched_faces()`: the rooms' four sides, the room across each, rooms beside on a wide side).
  The patch: `{schema, base, rooms, faces, doors, edges}`; `base` is the sha256 of the kept edges.json.gz (`EdgeTable.base_of()`).
  `--overlay` lays the user's edited overlay over the shipped layers (`BakeLoad.load(..., edited_overlay)`).
- `tools/door_rebake.sh --rooms=... [--map] [--overlay] [--out] [--base] [--dry-run]` runs it through `tools/godot_slot.sh` into
  `user://door_patch.json` (the machine's local layer, `EdgeWays.PATCH_PATH`; never data/world).
- The client layer: `EdgeWays.use_baked()` reads the patch if present; `EdgeWays.lay_patch()` lays it (patched faces win in `door()`,
  its edge records replace the baked ones); a patch whose base is not the loaded edges file is ignored with a log line.
- The editor hook: `DoorRebake` (src/runtime/features/edit/door_rebake.gd), owned by `OverlayDocument`: on a save it names the rooms
  whose door_looks, door_leaves, door_sizes or wall_kit changed since the last load/save, starts the tool with `OS.create_process`
  (background), polls each frame, then lays the patch and `MapWindow.rebuild_rooms()` for those rooms. No checkout (exported build):
  a status line and nothing else.
- Tests: tests/door_rebake_smoke.gd (fast), tests/test_door_rebake_sh.py.

Waits for P2.2:
- The sides refit: a TODO hook at the end of tools/door_rebake.sh for `python3 bake/side_compose.py refit --sides=KEPT --doors=PATCH.json
  --edges=K1,K2 --out=OUT.json` (skipped with a note while the entry does not exist), and the client reading its output.
- FEAT.217's DoorLook: today's door record is what is re-baked; when DoorLook lands in EdgeWays._door, the same path re-bakes the full look.
- While the patch is on its way the editor's live overlay still makes the old client-side guess for the saved door (the live
  `_door` path exists until FEAT.217's client half deletes it); the patch then replaces it.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: step 3d (hand door edits re-bake at once) landed on main e76838d97; step 2 feat/207-reach; step 1's findings fix/p18-land-time 910e6dd76, fix/r2-ledge-holds-off
Implemented: step 1 (measured) and step 2 (the reach by content). Step 3 is designed, NOT approved: the coordinator puts it to the user.

Step 1, stage 1 of a release (arch, release-keep 041722 before the hills against 044608 with them; two story passes, then the real pass):
solve 12 -> 16 s a pass (story sweeps 9.5k -> 14.1k); the areas' land misty-block 5,960 -> 19,373 cells (14 -> 26 s), the Redhorn
1,389 -> 4,338 (15 -> 28 s) a pass; fine stamp 61 -> 75 s (story passes), stamp + surface 169 -> 182 s (surface flat at 92 s); planes flat
at about 152 s. The cause, the hill holds (landform_hold): their late moves seeded the areas' land (fixed in fix/p18-land-time) and
the lifts compounded (775 rooms over 3 units, up to 35), so the holds are off (fix/r2-ledge-holds-off). With them off stage 1 is back to
about 464 s. Where a pass goes: solve 12-16 s, areas' land about 30 s, stamp 60-75 s; real pass also surface 92 s, planes 152 s.

Step 2: bake/reach.py, `python3 bake/stale.py reach WORLD --keep K --state S NAME=PATH... [--json]`: the rooms (and cell rects of
position-only entries) a change since the kept release reaches, read room by room from the hand layers (by id/key), found.json's
`bake` section, and the kept copies of settle, census and edges; code, knobs, map, arda, readings and anything it cannot place are
`unbounded`. A pure content diff: no rings, no solve. tests/test_stale_reach.py. Open: layout_hand `fp:` fingerprint keys need
mapping to bake rooms; found.json's `layers` stamp is skipped on the assumption the layout diff covers it.

Step 3 design (the step-1 judgement): do NOT window the height solve (12-18 s a pass, global by nature: readings orders, unions, water
reaches, areas re-solved whole, Gauss-Seidel carrying a change along a sweep; a window is faithful only with a growing boundary check
and saves little). Run the solve in full each pass; the rooms whose floor moved >= 1 mm against the kept bake (bake/touched.py already
measures this) plus reach.py's rooms and rects are the touched set. Then (a) re-run only the knowledge areas whose region the touched
set meets (the areas' land, tools/world_bake.py land_stage) over the kept coarse land; (b) re-stamp only the touched rooms' rects over
the kept stamp state (bake/surface_resume.py keeps it; fine_stage.fine_stamp() needs a window mode); (c) touched.json from (a)+(b) for
the existing surface and planes tile replay (bake/tile_keep.py, --touched). release.sh: when reach is bounded, stage 1 takes this path
instead of `full`; stale.py says the reach in one line. Expected for one hand edit: about 3 x 15 s solve + small land/stamp windows +
touched tiles = 1-2 minutes, not "well under a minute" (that would need the story passes' shifts reused). Faithful by construction
within the verify's tolerances; byte-equal outside the touched tiles. Validation as in the ticket (one hand height, one layout room
line; incremental against full on the same tree, between packages, the exclusive lane).

Next action: the area bake (FEAT.223's jobs), the record stays open for it
bake/touched.py, bake/release.sh, tools/world_bake.py (land_stage window), bake/fine_stage.py (stamp window).
Blockers / unverified: step 3 not approved; reach.py's smoke on a real landing diff (not only HEAD~40) waits for the next package.
