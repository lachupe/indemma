---
id: "FIX.1041"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1115f6b1cfec 2026-12-10"
stage: "shots"
branch: "fix/1041-hidden-way-out"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1041 — A found hidden way out of a cave frame still ends in rock: its patch stops 1.8 units past the side
## Goal and scope

Follow-up of MAPEDIT.1417 (branch fix/cave-way-out): every plain level way out of a cave-shell frame now opens onto its
outside cell (bake/frame_land.py frame_ways_out(), the shell's round mouth, the surround's way tile). Hidden ways out are
left with their flat rock end: 186 of the 436 ways out in shell frames are hidden. Opening them too tore their patches
(9-19 seam gaps, up to 9.5 units): a hidden way's patch ends END_PAST (1.8 units) past the side and is cut off at its far
end. So a hidden way out, once found, still ends in rock, as before. Make a hidden way out's patch reach the mouth, then
let frame_ways_out() take hidden ways too (one rule for every way out).

Real fault or stale test: a real fault, from the builder's census on the Python shell rebuild (notes
<storage>/tmp/hunt/caveout.md); not seen on a picture.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/1041-hidden-way-out (written by Codex, committed by the Bug Fixes session)
Implemented: `frame_ways_out()` includes hidden level exits under the same outside-cell rule. A discovery patch classified `OPEN_END` extends across the cell depth, keeps its lap at the far edge, and uses the same mouth geometry as a visible exit. The made-up fixture checks all four sides for concealment before discovery and a clear, joined mouth once shown.
Validation: `test_cave_shell.py` (62 passed, 1 skipped because the shipped shell is absent, 4 subtests passed), `test_cave_shell_ways.py` (41 passed), `test_frame_land.py` (57 passed), and `test_open_way_out.py` (4 passed), each run separately. `python3 tools/facts.py check` passed.
Next action: hand over; the bake package rebuilds the shells.
Blockers / unverified: quick_gate (Godot) and the in-game look wait for the package bake; test_cave_shell_census also green.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (1115f6b1cf 2026-12-10 A hidden way out of a cave frame opens onto its outside cell like any ); not re-verified by picture.
