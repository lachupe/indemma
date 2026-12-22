---
id: "FIX.587"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.587 — Verifier red: the new ruined wall kits break the kit rules (mannish_ruined leafless, ruined modules off, plain wall listed as a variant)
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

wall_kits_smoke (27 checks), door_leaf_kits_smoke, way_kit_smoke and face_cover_smoke: the ruined kits of FEAT.318 step 2 and the Numenorean kit models break the kit rules.

- `mannish_ruined has a leaf of its own, installed, or hangs the stone slab`; `every wall kit hangs a leaf a way's door can swing: ["mannish_ruined"]`; `mannish_ruined shows an open door`. Many map tests print `DoorLeafDispatch: the door on side N has no baked leaf ("")` (bridge_deck_crowd, exit_lines, face_cover, hud, instance_cache, placement_contract, props, side_one_drawer, town_sides, wall_foot_courses): probably the same leafless kit.
- `<kit> does not list its plain wall as a variant` for elven_ruined, elven_house_ruined, numenorean_ruined, mannish_ruined (the ruined kits list their plain wall among the variants; a file under two names is told as whichever was asked first). Likely also why `A look and a kit without one have none`, `The elven house keeps the elven doorway`, `The elven panel is its own variant`, `The defiled kit has its own wall and the dwarven doorway` fail.
- Off the module: `elven_ruined's wall is the kit's module` (3.83 wide), its wall_detail, half wall, doorway and `shaft meets itself`; elven_house_ruined's wall pieces; numenorean_ruined's and mannish_ruined's wall (`Ruin_Wall_*_Run`: z -0.5..0.5, straddling the line instead of its back on the boundary); `numenorean/wall-weathered` relief.
- face_cover_smoke: `11935:south (cover mannish_ruined): the cover stands on the hidden face only (z -0.50..0.50)`: the same straddling run.

Landing guess: de69b11b4 and 41feb546f (Desolation steps 2 and 3, 2026-11-19), 5e6b701fe (Numenorean models).
Stale, to remove with this fix (the old design; the triage could not land the removal while the real checks keep both tests red): the kit_for row `elven ruined -> elven_house`, `A ruin of Men is the whole kit, it has no ruined variant`, door_leaf_kits' `a pair for the elven arch, one leaf for the dwarven doorway` (the Numenorean kit has its pair since 5e6b701fe).

## Acceptance

- wall_kits_smoke, door_leaf_kits_smoke (its kit checks), way_kit_smoke and face_cover_smoke green; no `no baked leaf` error in the map tier.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Outcome 2026-11-21

Landings found by reading the kits' diffs: de69b11b4 (elven_ruined, elven_house_ruined, numenorean_ruined, from installed
pieces of 11-12), 41feb546f (mannish_ruined and numenorean_ruined's wall the desolation runs), 5e6b701fe (the Numenorean pair,
which made door_leaf_kits' "only elven kits have a pair" stale). Four more wall_kits reds were not the ruined kits':
f3617a5c6 (FEAT.314) gave each CaveKit cache key its own FarLevels copy, so one file under two keys was two meshes ("The
elven house keeps the elven doorway", "The elven panel is its own variant", "The defiled kit has its own wall and the dwarven
doorway"), and "A look and a kit without one have none" named rough, which has its course since 6ca8a7b0e (FEAT.284).

Fixed at the source:
- Geometry (store packs wallkits and props, store b308de91; tools/blender/fit_box.py per axis, height and depth kept):
  elven_ruined wall 3.83, wall-b 3.93, wall-half-ruined 4.18 to 4.00 m; its cracked arch 4.22 to 4.40 m and centred on the
  side; elven_house_ruined wall-ruined 3.90, wall-window-empty 4.17 to 4.00 m; numenorean/wall-weathered 4.16 to 4.00 m;
  Ruin_Wall_Mannish_Run and Ruin_Wall_Numenorean_Run moved 0.5 back (z -0.5..0.5 to -1..0, their back on the boundary; the
  props draw them centred, so the ruin courses are unchanged). Provenance notes in data/asset-provenance.json and the
  desolation catalogue.
- Kit data (WallKitRule.KITS): no ruined kit lists its plain wall as a variant; elven_ruined's half wall is elven/wall-half
  (`wall-half-ruined` is a whole panel broken on one half, by its brief: a variant), its column the elven parts and the
  stump `kept`; mannish_ruined hangs the mannish plank door (iron gate by name) instead of nothing; numenorean_ruined takes the
  whole kit's pair, corner and column; numenorean/wall-weathered leaves numenorean's `kept`.
- CaveKit.loaded(): one levelled mesh per file (kept under `file:<path>` in its cache), so a kit that borrows a piece shares it.
- Tests: the stale kit_for row (elven ruined roofed -> elven_house) and "A ruin of Men is the whole kit" removed, rows of the
  new rule in their place; the course check names earth.

Not in this branch: door_leaf_kits' stale pair check ("a pair for the elven arch, one leaf for the dwarven doorway", stale
since 5e6b701fe). The gate runs every test file a branch touches and door_leaf_kits_smoke stays red on FIX.589's furniture, so
removing it here would stop this landing; FIX.589 removes it with its fix (noted there). Its kit check ("has a leaf of its
own") is green here.

The map tier's `DoorLeafDispatch: the door on side N has no baked leaf ("")` lines were not this kit's (the triage's guess): the
leafless kit baked the leaf "none", which hangs nothing without an error; the lines name doorways whose door record is empty
(RoomDoors.build_doorway()'s door_of() gives {}, so the leaf is ""), and stand on the fixed bake too (37). A ticket of their own.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

2026-11-21 (FIX.587 worker, solo): a ruin of Men's door hangs the mannish kit's own plank door (the iron gate by its name),
not nothing. The author's note said "nothing hangs in a ruin's doorway", but a DOOR exit of the map opens and shuts, and every
kit hangs a leaf a way's door can swing (way_kit_smoke); an open way through the ruin still hangs nothing in the empty
opening. The user may prefer another leaf (a broken or weathered one) once one is modelled.
2026-11-21: the ruined elven and Elven-house runs are wholly ruined (their plain wall the broken panel, the other broken panels
its variants), not "broken walls among whole ones" as dwarven_ruined: that is what the kits' authors wrote; only the plain
wall's double listing went.
2026-11-21 pictures (preview bake at 52a64ef5c, captures 11935, 13317, 5580, 3907): 11935's ruined Mannish walls stand inside
the room on both sides and its two doors hang the plank door; 5580 and 3907 (Numenorean ruin) close their runs. In 13317 the
elven half-width pieces beside the ruined doorway are the whole, white elven/wall-half among the tan ruined panels: no ruined
half-width piece is modelled (a model request for one would match them).

## Handoff / resume

Updated: 2026-11-21 CET (FIX.587 worker, solo on arch)
Commit: branch fix/587-ruined-kits (worktree ~/mume/mume3d-fix587): 509a41880 kits and refits, f353bec7c store.json (store b308de91),
98fd10dfa imported_pieces kept, 52a64ef5c CaveKit cache, then this record.
Implemented: see Outcome.
Validation: wall_kits_smoke, way_kit_smoke, far_levels_smoke, architecture_smoke green; door_leaf_kits_smoke's kit checks green (its
furniture red is FIX.589's); face_cover_smoke's 11935 checks green (its 11594 red is FIX.597's); preview bake steps=land at 52a64ef5c
PASSED with pictures (~/mume/storage/tmp/preview-mume3d-fix587/capture); `tools/preview_bake.sh --verify` on that bake PASSED (map tier
reds uncompared: no stored main result; 39 reds, all named by the triage's other tickets).
Next action: in ~/mume/mume3d-fix587: setsid nohup tools/land.sh --session=fix587 --gate --bake-from=$HOME/mume/storage/tmp/preview-mume3d-fix587 --cleanup > ~/mume/storage/tmp/fix587-land.log 2>&1 < /dev/null &
Blockers / unverified: door_leaf_kits' stale pair check left for FIX.589 (see Outcome). The map tier's `DoorLeafDispatch ... no baked
leaf ("")` lines remain (37 on this bake, 29 in the verifier's run): not this kit. The leafless mannish_ruined baked "none"; these are
doorways whose door record is empty (RoomDoors.build_doorway() door_of() {} -> leaf ""), via room_doors.gd:124/133: a new ticket.
