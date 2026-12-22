---
id: "FIX.404"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-08"
---

# FIX.404 — Red on main: band_line_smoke, too few natural borders to measure (premise stale after P2.2)
## Goal and scope

FEAT.67 (room sides), P2.2. `tests/band_line_smoke.gd` is red on main (01ae84349, run alone, uncached, 29 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/band_line/band_line_smoke.log`.

Failing check(s):

- `The places have natural borders to measure: 9 sides`

Reading: The test's places have only 9 natural-border sides left to measure, below its floor. Premise stale after P2.2 (the band machinery is going): remove or rewrite.

## Acceptance

- `band_line_smoke` removed (the rule it guards gone with the band) or rewritten to measure what the side pieces draw; either with the
  reason in the commit, and the user told in game terms.

## Validation

`tests/run_all.sh --jobs=1 --no-cache band_line_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Branch: fix/67-reds-399-404 (not landed; lands in a package with FIX.405)
Implemented: removed tests/band_line_smoke.gd. It read the room-built border accents (RoomBorders/BarrierBatch), which the bake's side
  pieces replaced on the land; only 9 sides were left to measure. The rule it guarded ("nothing natural on a cell line", the user 2026-10-18)
  now holds over the bake's own courses: tests/test_side_pieces.py test_every_natural_course_wanders_off_the_cell_line lays every natural kind
  on a course's wandering centreline at both band depths and asks for a median wander >= 0.3, a median range >= 0.8 and no side on one
  ruler line (the old thresholds).
Next action: land with a bake (side_compose changed); then rerun the four map tests on main.
Blockers / unverified: no capture taken.
