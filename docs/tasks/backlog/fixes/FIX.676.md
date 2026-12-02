---
id: "FIX.676"
kind: "fix"
status: "open"
priority: "P1"
area: "water/land"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/sea-mask-test@8a11b5082"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 sea_colour_smoke"
---

# FIX.676 — sea_colour_smoke: the sea beside the Lhun's rooms read through the rooms, Arda's coast accepted (red on main)
## Goal and scope

sea_colour_smoke is red on main (b92e3aa82, and on every branch that touches water, so feat/water-ssr cannot land):
"west of River Lhun 104394 is the sea: water false, mask false". The check reads a pinned grid cell, (59, -64), and looked like a
stale pin (as FIX.303's Lake Evendim cell was). The user, 2026-11-27: "this stale vectors might be watch guards for the lhun
situation". It is: the guard of FEAT.54, the user at River Lhun 104394 on 2026-10-16: "I need deep blue water to the west of this
room (and all similar rooms), with strong waves".

Found (arch, probe tools/fix676_sea_probe.gd in ~/mume/indemma-waterbase on main b92e3aa82, the shipped world):
- 104394 River Lhun stands at cell (61, -64). Of the cells west of it on its row, x 60 is water and the sea's mask; x 55..59 are
  LAND (classes not water). The same at the mouth: 104364 (61, -62): x 60 sea, x 55..59 land.
- The gulf's own rooms are fine: 104383 (61, -75) and 104381 (62, -74) have sea on all of x-6..x+2; the pinned gulf cell (61, -75)
  is water and sea. The Sea of Rhun's pinned cell (871, -176) is water, not sea (correct).
- An off-screen picture looking west from 104394 (arch:~/mume/storage/water-ssr/r4/sea-104394-eyes270-low.png): a shore with trees
  about a cell away, not open sea.
- Green on 2026-11-25 09:02 (verifier at a5a87b1c0). Landed since, on this coast: the new merged map of 2026-11-25 (rooms may
  have moved), the sea cliffs along the Gulf of Lhun raised (fix/sea-cliffs, s1125r, 31ddae510; "no strip of high ground into the
  open Gulf beside the raised sea cliff"), FEAT.271 step 3 (878 A Dwarven Home's shore by the Lhun mouth, c5fd91a1e). Not yet
  told apart: the store keeps only the latest world.

Then (bake worker, 2026-11-27, read on the shipped world and the release's kept snapshots on arch): the land there is Arda's. The
relief prior (01-fit, arda_level) on row -64: x 56 19.0, x 57 18.9, x 58 16.5 (lowland from 16), x 59 15.5 (exactly bake/arda.py's
shore line), x 60 13.0 (sea), the room at x 61 11.0; row -62 the same. In the 11-24 world on the old map x 56..52 were land too and
only x 59 water: the open sea west of these rooms was never more than that knife-edge cell; the pin passed while x 59 fell on the
sea side (-0.4) and failed when the map of 11-25 nudged it to +0.1. The three landings named above are not the cause. MAPEDIT.46's
hand carve (bake.json coast.carve: cells [60,-59], [60,-60] west of 104361/104362) keeps the one cell of sea where Arda had land.

Decided by the user, 2026-11-27: "lets accept the arda coast". No land change, no bake: the test reads the sea beside the rooms through
the rooms (sea_beside_checks(): the cell west of 104394 and of 104364 is water in the sea's mask, The Gulf of Lhun 104383's own cell
too), the pinned gulf cells go; the Sea of Rhun's pin stays (no room names that sea; it passes).

The user, 2026-11-27, on hearing this: "if i scream that the border between the sea and rooms with the water in lhun is again
back (sides of the rooms, which contact sea terrain outside of the map), this will likely be the problem". So a report of the old
seam at the Lhun (the rooms' sides that meet the world's sea past the map: FIX.112, FIX.271, FIX.298, MAPEDIT.2) points here
first: the land west of 104394 and the mouth rooms turned back from sea to land.

## Acceptance

- sea_colour_smoke green on main's world: the cells beside 104394 and 104364 (west) and 104383's own are water in the sea's mask.
- FEAT.54's wish held where Arda allows: the Lhun's last rooms meet the sea on their west side, no seam of land between.

## Validation

`tools/quick_gate.sh sea_colour_smoke` on arch (below).

## Decisions and evidence

- Arda's coast accepted (the user, 2026-11-27); a wider hand sea strip (more coast.carve cells) was the alternative, with a bake.
- Test only, no bake.

## Handoff / resume

Updated: 2026-11-27 CET
Commit: fix/sea-mask-test
Implemented: tests/sea_colour_smoke.gd sea_beside_checks(); the record.
Validation: arch worktree indemma-fix676 at 8a11b5082: tools/quick_gate.sh sea_colour_smoke PASSED in 116 s (4 of 4 tests,
29 Python modules); logs arch:~/mume/storage/tmp/indemma-gate-3965599.
Next action: the coordinator lands fix/sea-mask-test, then feat/water-ssr.
Blockers / unverified: none.
