---
id: "FIX.332"
kind: "fix"
status: "done"
priority: "P2"
area: "props/tests"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.332 — props_smoke counts shelves and benches the reread no longer places (1765, 38115)
## Goal and scope

props_smoke fails on main: 1765 shelf 3<4, 38115 bench 2<3. It broke between cee34f7f4 and 50010e35f, that is, at
fff34be11 (readings_sides rebuilt on the shipped land) or the merge c27b43344 (mume-95's bisect, 2026-11-01).

## Acceptance

- props_smoke asserts rules (a prop stands on its floor, inside its room, nothing overlaps), not per-room counts of a kind.
- If the reread places fewer shelves or benches than before, that is the reread's decision (FEAT.126), not a defect.

## Validation

props_smoke on main's map tier.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none

Capture rooms: 1765, 38115

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a props_smoke count ticket; the 1765 shot shows a small walled room with a few props along the back wall but shelves cannot be counted, 38115 (benches) was not captured, and the note says nothing is implemented.

Look at: Run props_smoke on main; check shelf count in 1765 and bench count in 38115.

Pictures:

## Closed (2026-12-17)

Covered by FIX.1029 (done), which lists this ticket: commit 2fb60fbda6 (2026-12-11, on main) put props_smoke back in the map tier,
and 6b3ed9c501 moved it to read maps through the bake. tests/props_smoke.gd no longer asserts shelf and bench counts at 1765 and
38115; the column and set checks (`SET_COUNTS`) bake made-up rooms with known inputs and assert the rule. The 2026-12-01 picture
verification was UNSURE only because a test ticket has nothing to photograph, and predates that landing.
