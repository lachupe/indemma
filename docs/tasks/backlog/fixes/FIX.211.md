---
id: "FIX.211"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.211"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.211 — Standing on the Treetop Enclave the window draws it alone (world storeys over the ground)
## Goal and scope

FIX.210's finding: since FIX.111 (082648103, night/places) the Treetop Enclave (110653) stands by hand a storey over the
Dense Grove (110643) in the world frame. Standing on the enclave the window drew only that room (`views` 1,
`lowest_storey` 1); the grove and the forest round it were put away into the cache's storey-0 entry, undrawn. Before
FIX.111 both were drawn. Owned paths: `src/runtime/world/map_window.gd` (key_storey()), `tools/found_gd/layout/storeys.gd` (comment),
`tests/plans_late_smoke.gd`, the stair-pair finders of `tests/instance_cache_smoke.gd` and `tests/reach_preload_smoke.gd`.

## Acceptance

- Standing on 110653 the grove 110643 and the rooms round it (plans_late_smoke's NEAR) are in `window.views`, the window
  drawing from storey 0 up.
- Towns' FIX.71 rule and instances unchanged; world storeys under the ground (-1) drawn alone as before.

## Validation

`tests/plans_late_smoke.gd --map=/home/db/mume/adra.xml`: ok, 11 checks; with key_storey() reverted the new check fails
("missing: [110643, 110642, ...], 1 views, lowest storey 1"). Gate: see Handoff.

## Decisions and evidence

Cause: `src/runtime/world/map_window.gd` key_storey(), `if frame == MapLayout.WORLD: return storey` -- a world room's own storey,
so floor_storey() was its own and window_rooms() drew one storey; `Storeys.over_town()` says "Never in the world".
Fix: key_storey() keeps a world storey over the ground (storey > 0) under storey 0 (`return 0 if storey > 0 else
storey`). One key per storey, as FrameCache needs: a step up from the grove onto the enclave switches nothing, the
enclave built ahead at rest beside the grove's rooms; floor_storey() is then 0 (but a room under rock keeps its own),
window_rooms() draws the body's storey and the ground under it, and roof_level() roofs the ground's buildings.

World rooms affected (adra.xml with the shipped layers): 21,238 on storey 0, 56 on storey 1, 61 on storey -1 (caves,
underwater, under bridges: unchanged). Of the 56, 52 have a world room within 2 cells on storey 0 (trees, flets and
talans of Lorien, Lethorien's Tree House, the mountain pass 111421-111428, On Top of a Crumbling Tower 13663, Old Outlook,
Steep-walled Shelf...): drawing the ground under them is right -- each was drawn alone before, the same bug as the
enclave. 4 (108052 Vertical Wall of Spider Web, 109137, 109138, 109193) have none so near; they draw the storey-0 rooms
of their reach, if any. Two are roofed (744 Above a Mine Entrance, 110034 Within an Old Oak), none underground.

Unverified: not seen in the game. The distant map's ground floor under a storey (MapHorizon.show_ground_below()) is
level 0's batch as kept when the body went up, its rooms drawn in detail then hidden; rooms of storey 0 that come into
the window while walking on storey 1 (Lorien's flets) are drawn over their distant tile -- look for doubled floors.

Closed 2026-10-25 by test: plans_late_smoke (on the Treetop Enclave 110653 the grove 110643 and the rooms round it are in window.views, drawn from the lowest storey up), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: 6372fa624 (code and tests) on night/storey, records after it
Implemented: world storeys over the ground kept and drawn with storey 0 (MapWindow.key_storey()).
Validation: plans_late_smoke ok alone (11 checks). `tools/quick_gate.sh --map=/home/db/mume/adra.xml plans_late_smoke
local_spaces_smoke instance_cache_smoke upper_storey_town_smoke storeys_below_smoke frame_cache_smoke reach_preload_smoke
far_ways_smoke horizon_smoke`: "FAILED in 1891 s", 10 of 12 tests passed (/tmp/mume3d-gate-1613442). The two red are
timing checks only, the same without the fix: instance_cache_smoke's step into Bree 34.1 ms (under 12) and out 35.3 ms
(under 16), red as well in the 00:48 gate on main (33.1 ms); reach_preload_smoke's step median 15.3 ms/fastest 8.6 (under
8), longest fill frame 127.8 ms, 57 % stands at arrival -- run alone with key_storey() reverted the same three (15.1/8.7,
128.4 ms, 57 %). Their storey checks pass (pairs 117687-119391 and 606-17679). Long tier for the desktop: instance_cache,
reach_preload timings.
Next action: the user looks in the game: stand on the Treetop Enclave (110653, up from 110643 east of the Grey Havens),
on a Lorien flet (21923 On a Flet, 21952 Large Talan) and on the mountain pass (111427): the ground under them is drawn.
Blockers / unverified: in-game look; the distant ground floor under detailed rooms while walking on storey 1.
Proposed TODO / changelog text: "Up a tree, on a flet or a pass a storey over the ground, the world under it is drawn
again (FIX.211): standing on the Treetop Enclave, a storey over the Dense Grove since FIX.111, the window drew the
enclave alone; a storey of the world over the ground is now drawn from the ground up, as a wall walk over its town."
