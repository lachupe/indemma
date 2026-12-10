---
id: "PERF.43"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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
