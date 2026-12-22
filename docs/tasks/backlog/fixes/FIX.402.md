---
id: "FIX.402"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-08"
---

# FIX.402 — Red on main: growth_doors_smoke, no growth either side of the north opening of 5174
## Goal and scope

FEAT.67 (room sides), P2.2. `tests/growth_doors_smoke.gd` is red on main (01ae84349, run alone, uncached, 39 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/growth_doors/growth_doors_smoke.log`.

Failing check(s):

- ` 5174 (north): four flanks of growth (0)`
- ` 5174 (north): two flanks either side of the gap: [0, 0]`
- ` 5174 (north): the growth stands from the gap's edge (inf) out past the band's thinning (0.00)`

Reading: The north opening of 5174 has no growth at all on either side of the gap: likely since the side pieces replaced the old band there.

## Acceptance

- `growth_doors_smoke` green on main, with the rule it checks kept (no lowered limit or removed check without the user's word).

## Validation

`tests/run_all.sh --jobs=1 --no-cache growth_doors_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Branch: fix/67-reds-399-404 (not landed; lands in a package with FIX.405)
Implemented: the premise moved, not the look. Since S2 (FEAT.67 P2.2) SideDraw draws a door of growth's side: the bake lays the growth
  (thicket enclosure, heroes, a tree) either side of the gap with posts and a lintel, and GrowthDoorway.build(baked_frame) hangs only the
  leaves; the test looked for the room's own flanks. 5174 north, 105399 east and 111768 west carry 15-25 bake pieces each. The test now, where
  SidePieces.drawer_of() says bake, reads the bake's pieces of the edge (tests/baked_side.gd): growth on both sides of the gap, from its edge
  (<= 1.8) out past 4.5, at least 1.9 tall, and no flank of the room's own (one drawer). The client-flank checks stay for sides the room draws
  (1552 east, a secret). growth_doors_smoke green.
Next action: land with a bake (side_compose changed); then rerun the four map tests on main.
Blockers / unverified: no capture taken.
