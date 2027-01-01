---
id: "FIX.2407"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The hole check looks under every built room and Moria's way down in 34322 is closed"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead tests.test_cave_shell"
deep_check: "the check in memory over every frame with a built room over a cave"
track: "Bugfixing"
landed: "74926223b4f9 2027-01-01"
landed_work: "376476b8b487"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "remaining": "The hole check still forgives edges at a built room of a storey above that stands beside the cave, which the second acceptance line rules out: count them over all frames and show rock behind each, or change the line with the reason.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "74926223b4f9 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: The hole check still forgives edges at a built room of a storey above that stands beside the cave, which the second acceptance line rules out: count them over all frames and show rock behind each, or change the line with the reason. \u00b7 planned: scenario \u00b7 The hole check looks under every built room and Moria's way down in 34322 is closed"
---

# FIX.2407 — The cave shell's hole check does not look under a built room: a way down in Moria 34322 has a gap beside room 34323
## Goal and scope

Found 2026-12-30 by the map-wide control of FIX.2401, not asked by the user. The hollow's hole check (mesh.loose_edges(), held to
LOOSE_MOST 0 at the bake) forgives every edge within the rectangle of a built room of any storey above (mesh.declared()). Since
FIX.2401 a dry cave keeps a closed roof there, so only a bridge's open part over water needs that. With the exemption narrowed to
built rooms of the same storey and those open parts, all 117 storeys of the 47 other frames with a room over a cave are clean and
one place in Moria is not: storey 0 of space:moria, four loose edges at x 1753.7, y -3309, heights -4.6 to 0. A way down in cavern
34322 runs up to the side of built room 34323, and its lining stops 1.72 units short of that side. The old code has the same gap.
Outcome: the lining of a way that runs into a built room's side ends on that side, and the check looks under every built room.
Not in it: a wider tolerance (DECLARED_NEAR stays).
Depends on: FIX.2401.
Constraints: the bake's check stays at 0 loose edges, so the gap is closed before or with the narrower exemption.

Fact and owner: `cave.under_built` (bake/cave_shell/mesh.py:under); no new fact.

## Acceptance

- No look from the way down of 34322 passes between its lining and the side of 34323 into nothing.
- mesh.declared() forgives no edge for a built room above, except the open part of a bridge over water.
- Every frame with a built room over a cave has 0 loose edges by that check, Moria included.

## Validation

Fast: tests/test_cave_shell.py, tests/test_cave_shell_overhead.py with a made-up way down beside a built room's side. Deep: the
check in memory over every such frame (FIX.2401's control). No bake for the proof.

## Decisions and evidence

The change to mesh.declared() was tried on FIX.2401's branch and taken out, because the gap would have stopped the next bake.
Folds rose in Moria's storey -1 by a few edges at the plane where two pressed pieces lie on each other: flat, closed, not seen.

## Handoff / resume

Updated: 2026-12-30
Next action: trace why ways.rim_loops() leaves the loop open there.
Blockers / unverified: none.

## Independent review 2026-12-31 · 3d030a695d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 3d030a695d
- verdict: land
- check: test_cave_shell_ways.py
- source: <storage>/topics/bugfixing-1230/review-348.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

31 Dec: the hole count on the next-bake branch @ 90393915cb, Moria's lowest storey: 0 holes with the cure, 4 without it (storage/topics/bugfixing-1230/moria-holes/with.log, without.log). Next bake.

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: test_cave_shell_overhead.py
- remaining: The hole check still forgives edges at a built room of a storey above that stands beside the cave, which the second acceptance line rules out: count them over all frames and show rock behind each, or change the line with the reason.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
