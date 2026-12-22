---
id: "FIX.252"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.252"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.252 — roads_smoke and segments_smoke fail on main: float32 gate tolerance; SideGaps.mark drops slivers

## Closing evidence

Closed 2026-10-29 as done: 139d65409 is on main. Not done: a visual check of patch:mume:15286448's walls. Triage 2026-10-29 (critic-tickets TS-5).

## Goal and scope

`tests/run_all.sh --no-cache roads_smoke segments_smoke` failed both on main (8e5c50bb2), before and after FIX.249.
Owned: `src/runtime/map/side_gaps.gd`, `tools/found_gd/rooms/room_facts.gd` (`cut_points()`), `src/runtime/rooms/map_room_view.gd` (`plan_side()`),
`tests/roads_smoke.gd`, `tests/segments_smoke.gd`.

## Acceptance

- A room's side built in pieces is covered end to end however near two rooms' sides come (no sliver dropped).
- roads_smoke's "no crossing shifted at a gate" checks the rule at a tolerance above Vector2 float32 resolution.

## Validation

`tests/run_all.sh --no-cache roads_smoke segments_smoke`: 2 of 2 passed (was 0 of 2). `tools/quick_gate.sh` once.

## Decisions and evidence

**segments_smoke (real geometry bug, latent since 381e5d7d2, FIX.66b).** `SideGaps.mark()` cut a CITY room's plain
boundary pieces at the ends of the layout's gaps and dropped every resulting piece no longer than
`MapLayout.RECT_EPSILON` (0.001 cell) -- including a whole piece that short. In the displaced space
patch:mume:15286448 the solved rects sit a few ten-thousandths of a cell off the grid lines (117674 spans
y -104.833664..-104.500328; 120170 y -105.166565..-104.833443), so the gap began 0.0005 after the side's end
(-105.499496 vs -105.5) and plan_side left a 0.00033 piece at the other end: both slivers were dropped, leaving the side
open there (117667 w, 117719 e, 120170 w/e). Fix: one cutting rule, `RoomFacts.cut_points(cuts, from, to, epsilon)`,
which snaps a cut a sliver from the previous cut or the end onto it and always keeps from..to whole; `SideGaps.mark()`
and `MapRoomView.plan_side()` (the same drop-the-sliver pattern at ALONG_EPSILON) both use it. A contract check in
segments_smoke `planned()` reproduces room 117667's case. The data that exposed it (the space's off-grid rects) can't be
dated: older commits can't run since the map moved to the store.

**roads_smoke (test tolerance below float precision, since 18bcb35fe).** The gate pair 2853-3144 is not shifted:
`crossing_shift()` returns 0.0 across a door. The test measured |crossing - middle of shared| * 16 against 0.0001
units, but crossing and shared are Vector2 (32-bit): at x = 180 cells the middle of (179.66667175, 180.33334351) is
180.0000076, i.e. 0.00012 units off -- reported as "by 0.00". The rule is kept; the tolerance is now
`SHIFT_TOLERANCE` = 0.01 units, the threshold the test already used to count shifted crossings.

**D6 merges ruled out:** 15d59fc0c, 08decfe76, 173430feb change only comment/docstring lines in src/, tests/, tools/.

## Handoff / resume

Updated: 2026-10-22
Commit: branch fix/roads-segments
Implemented: RoomFacts.cut_points(); SideGaps.mark() and plan_side() use it; roads_smoke SHIFT_TOLERANCE; segments_smoke contract check.
Validation: the two smokes 2/2 --no-cache; quick_gate once (see commit).
Next action: integrator lands.
Blockers / unverified: no visual check of patch:mume:15286448's walls (pieces now up to 0.0005 cell longer).
Proposed TODO / changelog text: FIX.252: a town room's side no longer loses a sliver where a space's rooms stand a hair off the grid; roads_smoke's gate check tolerates float32.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed with commits (TS-5, critic upheld)
