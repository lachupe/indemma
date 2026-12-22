---
id: "PERF.43"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "c584eca99f7f 2026-12-10"
closed: "2026-12-10"
---

# PERF.43 — the far ring past the window: lids, spaces' models, coarser far meshes, the town window (run time)
Design: `<storage>/perf/hlod-1210/DESIGN.md` (2026-12-10, read from perf/laptop-reach 58670c2a53). Study before it:
docs/perf/hlod-lod-study.md. Answers PERF.23 (merged static meshes) and PERF.44 (pictures for far trees); takes the
small half of PERF.20 (grid guides).

## Goal and scope

The user, 2026-12-10, on the weak laptop with an integrated GPU (verbatim): "I think main issues might be trees and
other smaller objects." / "What I also see happening is that rooms get "detailed" very slowly. May be we should change
how the laptop renders the rooms around the player to less aggressive filling? Because it just does not manage to
render all of them anyways." / "lets implements your ranked list one by one" / "go on with the 3, 4, 5".

One ladder owned by DrawReach, all run time (nothing under bake/, src/shared/ or data/):

1. `window.reach`: rooms in detail (MapRoomView) to 5 / 8 / 8 cells (laptop and Minimum / Balanced / Full); whether a
   space's storey is built whole is one row beside it (`DrawReach.WHOLE_STOREY`: no / yes / yes).
2. `far.reach`: the far ring to 7 / 12 / 15 cells from above, 6 / 10 / 15 through the eyes: the bake's sides
   (SideDraw), the forest band, the lids of buildings whose rooms are not built (WindowRoofs), the models of the spaces
   their rooms lead into (LocalSpaces). `MapWindow.far_rooms` is the set; the lid and the model are the same nodes
   before and after the rooms are built; no camera range ends them (FIX.552).
3. `far.bias`: outside the window's square the far ring's meshes draw a coarser level, 0.25 / 0.5 / 1.0 (provisional
   until the laptop measures, M2 of the design).
4. Level 0 (MapHorizon) past the far ring, and under it wherever a room is not built (`room.level`).
5. Grid guides: one MultiMesh under the window while the grid is on (WindowGuides), none while it is off.

Never in the far ring: exits and their words, entrances and doors, ways up and down, figures, labels, lights, props,
containers: they exist only in a built room.

## Acceptance

- On the laptop preset: far houses have roofs from 5 to 7 cells; inside a town of its own the window builds no room
  past 5 cells; the far ring's primitives (M1/M3 of the design: the hlod study probe at 117089, a town room, 8778) fall
  with `far.bias` and the pictures at camera sizes 21, 35, 52 and through the eyes pass the user's look.
- The contract checks hold (tests/far_ring_smoke.gd, tests/window_reach_smoke.gd check_town(),
  tests/graphics_settings_smoke.gd check_follow(), tests/filler_dial_smoke.gd).

## Validation

Godot smokes on the test machine (listed in the Handoff), then M1-M3 on the laptop (`tools/hlod_study_probe.gd`,
`--props=near`, one Godot at a time) and a look by the user. A code landing; no bake.

## Decisions and evidence

- 2026-12-10, Fable (design, `<storage>/perf/hlod-1210/DESIGN.md`): run time, no baked or merged stand-in; the switch
  has one owner, the window's set of rooms; no visibility parent. PERF.23 answered, PERF.44 closed into `far.bias`.
- Open for the user (design section 11), built behind one row each so either is turned off in one place:
  (1) a town of its own on Laptop and Minimum follows the window's reach (`DrawReach.WHOLE_STOREY["near"]`);
  (2) coarser far trees and walls on Laptop and Minimum, half on Balanced (`DrawReach.FAR_BIAS`). No ADR until the
  user's word; then one ADR for both.
- Decided in the build, against or beyond the design (the builder, 2026-12-10):
  - The window's square reaches `DrawReach.follow_window()` from DialFollow, which already owns the square, not from
    map_lighting.gd.
  - `whole_storey()` is read inside `storey_reach()`, the one place both `reach_for()` and `window_rooms()`' bound read.
  - A far lid is never built in a step: `sync_roofs()` (the whole pass) builds the lids of `views` and queues the rest
    in `roofs_dirty`; `update_boundaries()` therefore clears `roofs_dirty` before the pass, not after.
  - The fade pass still walks far lids: a lid whose rooms just left the window must be put back on and unfaded. A far
    lid fades only with its walls (MAPEDIT.789), never for standing between the camera and the body.
  - A building whose lid cannot be made (no cluster on the level, walked over) is queued again on each step while it
    is in the far ring; rare, no state kept for it.
  - Far spaces are the non-miniature spaces held by `far_rooms`; miniatures keep today's rule.
  - Grid guides: one dash mesh rotated per side; the material belongs to the window's WindowGuides (RoomExits' two
    static vars are gone, the ceiling lowered); which sides show is kept per room id and rewritten by every owner pass.
  - Contract check 5 ("never in a stand-in") is asserted over the lids; SideDraw's tiles are not in the made-up map
    (no side pieces file there), their reach is `DrawReach.far_reach()` (far.reach, check_follow()). Check 2 (no beyond
    tree inside the square) stays tests/filler_dial_smoke.gd's.
- The review (`<storage>/perf/hlod-1210/REVIEW.md`, 2026-12-10), fixed: F5 (the far bias keeps its layers in a field of
  32-unit cells and lays only the cells the square crossed, changed values only, nothing on Full, scope `far.bias`;
  layers are taken as not moving once in the tree, a layer leaving the tree leaves the field), F8 (`aim_far()` in
  refresh; `follow_far()` the one place that lets far lids and spaces go), F6 (a view leaving `views` forgets its
  guide bits), F2, F3, F4, F17 (room.level owned by `views`), F19, F20, F22 (a streamed leg in far_ring_smoke), F25
  (far_ring_smoke in the map tier).
- F23: the rule is the code's, written into room.level: with Discovery on no lid over a building none of whose rooms is
  drawn; a building half entered keeps its whole lid, as near lids always did (the design's rule 7 said "a room that is
  not drawn"; one lid per building cannot cover half of it).
- Left as notes (the review's, 2026-12-10):
  - F7 (the whole guide batch refilled on any change): the grid is a tool view; a buffer write is the cheap form when
    it shows in a measure.
  - F9 (`_far_held`/`_near_held` not stashed with the frame): after F8 `sync_spaces()` keeps the far-held spaces and
    `follow_far()` lets go only those in `space_roots`; a restored frame's far space missing from `_far_held` is wanted
    by `sync_spaces()` through `far_spaces()`. Revisit if a far space is seen missing after a switch.
  - F10 (`follow_far()` noted, not budgeted), F11 (far spaces built whole once nothing is pending), F12 (the fade pass
    walks far lids): costs to measure in M3 before changing a rule.
  - F13 (a far lid's height may move when its rooms are built): for M3's pictures.
  - F14 (two readers of "through the eyes"): agree in steady state, a frame apart at most; one owner when the eyes'
    reach is next touched.
  - F15, F16: notes that nothing is wrong.
  - F18 (`DrawReach.levels()` a plain setter beside the far.bias forbid): its callers are room-local batches; a forbid
    would be a new rule for the user to weigh, not a fix.
  - F24 (no test of real side tiles and layer plans against the square): needs a map with side pieces; the map tier's
    side_draw_smoke is the place.

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10
Branch: perf/far-ring (on perf/laptop-reach 58670c2a53)
Implemented: items 1-6 of the build (DrawReach ladder and far.bias; far lids; far space models; the town window row;
grid guides as one batch; tests and facts rows far.reach, far.bias, room.level, window.reach extended).
Validation: Python only (facts check, test_fact_owners, tiers); no Godot was run (a landing package owned the machine).
Godot tests owed: far_ring_smoke (new), window_reach_smoke, graphics_settings_smoke, forest_filler_smoke,
filler_dial_smoke, architecture_smoke, frame_budget_smoke, wall_settle_smoke, instance_cache_smoke,
local_spaces_smoke, local_spaces_synthetic_smoke, spaces_index_smoke, upper_storey_town_smoke, bank_storey_smoke,
discovery_smoke, smial_roofs_smoke, portal_icons_smoke, map_smoke, menu_smoke, side_draw_smoke, side_dial_smoke,
reach_preload_smoke; then the quick gate.
Next action: the Godot smokes and the gate on the test machine; M1-M3 on the laptop; the user's look and word on the
two open decisions.
Review fixes (2026-12-10): F5, F8, F6, F2, F22, F3, F4, F17, F19, F20, F23, F25 (Decisions). Still no Godot run.
Godot tests owed beyond the list above: far_ring_smoke now in the map tier with its streamed leg (check_streamed()),
graphics_settings_smoke check_follow() (the square moves, Full, a layer leaving and coming back), horizon_smoke
(HorizonView.follow_reach()), and the probe at a step on the laptop for `far.bias` in the long-frame log.
Godot run 2026-12-10 (one at a time, --jobs=1, on the merge with main 146e2f17b6):
- far_ring_smoke was red by its reading: it read MapHorizon's rows back with get_instance_transform(), which the
  headless renderer does not keep (the identity comes back), and FIX.1001 forbids the read. Fixed at the owner:
  MapHorizon.draws(id) is the one answer, show_pose(id) the one writer of a room's row from it (1235279220). Passes, 15 s.
- filler_dial_smoke: the old rule "no range on a band layer" against PERF.85's DrawReach.ring(); the rule is now "no
  range but DrawReach's" (9ee33ce377). spaces_index_smoke: the far ring's spaces were read as extra; the rule adds them
  by the test's own walk (468a65349d). Both to rerun.
- Red on main, not this branch, left as found (no file either test reads is changed by the branch:
  `git diff origin/main HEAD -- bake/ src/runtime/rooms/map_roof.gd src/runtime/world/instance_surround.gd` is empty):
  smial_roofs_smoke (44 "has a turf lid: thatch/slate/shingles", "0 models, 44 hills"): the test builds each MapRoof
  from MapBuildings.building(key), whose record has had no "roof" facts since rip-out cut 14 (200ac41a6e, roof facts
  only in MapBuildings.records()), so MapRoof.build() never sees roof.smial or roof.house and no lid is turf.
  upper_storey_town_smoke: "22047 earth wall top 3.50" reads BuildState.wall_top_by_bake(), the bake's number; "the
  surround is ... storey 1" follows MapWindow.surround_storey()/shown_storey(), neither changed by the branch. No other
  session's run of either since main 146e2f17b6 was found in storage.
- Passed: scripts_compile, reach_preload, instance_cache, local_spaces_synthetic, architecture, menu, window_reach,
  bank_storey, wall_settle, graphics_settings, frame_budget, side_dial, forest_filler, horizon, discovery, side_draw,
  portal_icons, map_smoke. Still owed: local_spaces_smoke; reruns of filler_dial_smoke and spaces_index_smoke.
Main's reds, proven at main 98ba11b581 (and 36a48d3383) in a clean worktree, the same checks word for word as on this
branch: smial_roofs_smoke (44 "has a turf lid: thatch/shingles/slate", "0 models, 44 hills"), upper_storey_town_smoke
("The surround is the town's ground, not bare land at the wall's height (storey 1)", "22047 ... earth wall top 3.50"),
spaces_index_smoke ("Room 117697 has its ceiling 5 frames on", "Room 117641 ..."), local_spaces_smoke ("over the shipped
layers and the fixture: [... res://data/world_overlay.json]", "At 117063, zoom 400 pitch 0.80, (384.0, 746.6667) on
space:high-in-a-tree picks one of its rooms or of a space nested in it, not 118054"). Passed on the branch after the
merge: far_ring_smoke, window_reach_smoke, filler_dial_smoke. Owed: the quick gate.
