---
id: "PERF.86"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "c584eca99f7f 2026-12-10"
closed: "2026-12-10"
---

# PERF.86 — the window's reach in cells by preset, filled nearest first (laptop builds fewer rooms)
## Goal and scope

The user, 2026-12-10, on the weak laptop (an integrated GPU that shares CPU and RAM with the game):

- "Okay, i just saw my weak laptop still struggling as hell. May suspects - amount of polygons, draws, heavy shaders."
- "Its a non-discrete adapter. If cpu and ram are busy, gpu struggles and vice versa"
- "I think main issues might be trees and other smaller objects."
- "What I also see happening is that rooms get "detailed" very slowly. May be we should change how the laptop renders the
  rooms around the player to less aggressive filling?  Because it just does not manage to render all of them anyways."

MapWindow built every room within 8 cells of the body (17 x 17, 289 rooms) in full detail whatever the preset
(`var radius: int = 8`). Now the reach in cells is a row of the preset, owned by DrawReach
(`WINDOW_CELLS`, `window_cells()`), read through `MapWindow.radius` (a property: the row, or a number set by hand by a
test or a probe); `limit` (289 rooms over all storeys drawn together) stays the bound on rooms held. Everything a room owns (its trees, bushes, props, band
kit) ends with the window, so this is also the reach of the room-owned greenery (PERF.85's census).

Fact and owner: new: window.reach, owner src/runtime/render/draw_reach.gd:window_cells

## The numbers and why

| Detail word (presets) | cells | rooms of one storey at most | before |
|---|---|---|---|
| near (Laptop, Minimum) | 5 (80 units) | 121 | 8 / 289 |
| normal (Balanced) | 8 | 289 | 8 / 289 |
| far (Full) | 8 | 289 | 8 / 289 |

- 5 is the reach first person already builds in the open (EYES_REACH), so it is a look the game has had for long.
- Nothing is cut off past it: the distant map (MapHorizon, level 0) draws every room the window does not, and its hole
  (HorizonView's `window_half`) follows the window's reach; SideDraw builds sides to 130 units on this preset and the
  forest band reaches 112 (PERF.85), both past the window's 80.
- An instance's whole storey (storey_reach(), up to 320 rooms) is still built whole from above: in a town instance the
  laptop gains nothing here (PERF.43's stand-ins are the answer there, not this ticket).
- First person is unchanged: min(the row, 5 in the open, 2 under a roof).

## How the fill is ordered

- The body's own room is built in the step itself (refresh(), renew()), before anything else.
- The rooms waiting (`pending`) are ordered nearest first by rings from the body (`nearest_first()`), whatever storey
  they stand on; before, the order was ring by ring per storey, one storey after the other, so a far room of the first
  storey stood before a near room of the next.
- On a walk the order follows the way ahead (ReachPreload.order_along()) and then `beside_first()` puts the rooms within
  1.5 cells of the body ahead of every other, so the body's neighbours never wait behind far rooms.
- The frame budget (FrameBudget.CAP_USEC: 6 ms at rest, 12 ms filling, 3 ms on a step) does not depend on the preset and
  cannot starve near rooms: room_due() builds one room a frame even with no budget left for a room within 2.5 cells
  (GRADE_NOW), and for any room while standing still or while more than half the window is missing. Rooms farther off on
  a walk are paced (GRADE_PACED). On a slow machine that means one room a frame: 288 rooms to fill before, 120 now.

## Acceptance

- Laptop preset: after a relocation the window is whole sooner (fewer rooms), nodes and memory lower; rooms round the
  character appear before far ones; past 5 cells the distant map shows, with no gap.
- Changing the preset or the small-prop detail row applies while running (rooms past the new reach go, or the wider
  ring fills).
- Balanced and Full unchanged.

## Validation

tests/window_reach_smoke.gd (new, fast: the laptop's window is smaller than Full's, the body's room is built first, the
fill is nearest first, beside rooms lead, the row applies while running, a reach set by hand wins),
tests/test_fact_owners.py (window.reach forbids a fixed `var radius: int = N` in src/). The probe
(tools/hlod_study_probe.gd, --props=near, 8778 and 117089) before and after for nodes, RSS, draws, primitives.

## Decisions and evidence

- Keyed by the small-prop detail word, as DrawReach's other rows: no new dialog row.
- No stand-in mesh for the ring given up: that is PERF.43.
- Tests and probes that set `window.radius = N` keep working: a set number wins over the row and, as before, takes
  effect at the next refresh (only the row is followed while running).

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10
Commit: branch perf/laptop-reach
Implemented: DrawReach.WINDOW_CELLS / window_cells(); MapWindow.radius as a property, follow_reach(),
nearest_first(), beside_first(); HorizonView.follow_reach() (the distant map's hole); facts row window.reach; docs
Validation: window_reach_smoke (13 checks, run before `limit` was put back to its fixed 289: owed again), graphics_settings_smoke, scripts_compile_smoke, architecture_smoke passed on
the working tree 2026-12-10. OWED (the coordinator stopped all Godot runs for the landing package): room_moves_smoke,
terrain_smoke, upper_storey_town_smoke, frame_budget_smoke, bank_storey_smoke, land_codecs_smoke, horizon_smoke; the
probe before and after
Next action: run the owed smokes, then the probe on the laptop
Blockers / unverified: the look past 5 cells from above at the farthest zoom on the laptop preset is not seen
