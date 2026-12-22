---
id: "FIX.1403"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Tests"
verification: {"test": "An edit of a rule that ran beside the sheets runs its check again; an unchanged one is read back"}
topic_plan: "self"
fast_check: "tests/test_verify_pieces.py"
deep_check: "after the next bake verify.land.code names the files verify.sheet.code names"
implementers: ["Test review", "Tests", "fea6116c-d17f-5648-b5c1-8cdff82eab75"]
stage: "handed-over"
branch: "tools/test-review-1221"
worktree: "mume3d-testreview"
stage_note: "@ fdd4c76a84bee8da4abdc5c6d643fa5f9185c291; review LAND (storage/test-review-1221/work/review-1222b.md)"
assignment: {"session": "fea6116c-d17f-5648-b5c1-8cdff82eab75", "name": "Tests", "machine": "archalpha", "worktree": "mume3d-testreview", "branch": "tools/test-review-1221", "started": "2026-12-21T22:47:15Z"}
---

# FIX.1403 — The release check keeps old verdicts when its own rules change: a second code record takes 57 of its files away
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?"
Outcome: a verdict of the release check is kept only while the rules that made it are the same. `checks.verify()` keeps its verdicts as pieces with a
code record, then opens a second step record in the middle (`WindowSheets(StepPieces(SHEET_STEP, ...))`, `bake/verification/checks.py`). A nested step
record takes the files that run from then on away from the outer one (`code_ran.step()`: "the files an inner step record sees stay out of the step
records outside it"). `verify.code` holds 39 files, `verify.sheet.code` 76, and 57 stand only in the inner one, among them `ground_census.py`,
`seat_census.py`, `landmarks.py`, `house_faults.py`, `held_over_drops.py` and `socket_fit.py`.
So an edit of one of these rules keeps the old verdict: an old "ok" stays ok, a repaired false red stays red.

Depends on: none. Related: BAKE.109 (which kept the verdicts), FIX.1155.
Constraints: ADR 0314, 0324 (code decides), ADR 0409 (what the gate may keep).

Fact and owner: none decided; the verdict store stays `bake/verification/checks.py`.

## Acceptance

- An edit of any file a check runs makes that check run again. A made-up check whose code changes gives its new verdict.
- Unchanged checks are still read back.

## Validation

Test-only: `tests/test_verify_pieces.py` (SheetRecord: a check run beside the sheets' record is read back unchanged, and runs again when a rule only
the inner record saw is edited). Deeper: after the next bake `verify.land.code` names every file `verify.sheet.code` names that a check outside the
sheets runs.

## Decisions and evidence

Read and counted 2026-12-21 in the store and the tree (main f8f05de054). About five lines: open the sheets' record before the verdicts' record, or
close it before the checks run. The branch `tools/test-review-1221` carries the same code. No wrong verdict has been traced to it.

## Handoff / resume

Updated: 2026-12-21 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix; a fresh reviewer checks the record first (ADR 0371)
Blockers / unverified: see the evidence
