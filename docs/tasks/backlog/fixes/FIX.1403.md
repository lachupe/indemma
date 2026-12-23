---
id: "FIX.1403"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "An edit of a rule that ran beside the sheets runs its check again; an unchanged one is read back"}
topic_plan: "self"
fast_check: "tests/test_verify_pieces.py"
deep_check: "after the next bake verify.land.code names the files verify.sheet.code names"
landed: "4f2c10f09f7c 2026-12-22"
landed_work: "fdd4c76a84be"
implementers: ["Test review", "Tests", "fea6116c-d17f-5648-b5c1-8cdff82eab75"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_verify_pieces.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "4f2c10f09f7c 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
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

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_verify_pieces.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
