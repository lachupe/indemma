---
id: "FIX.885"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.885 — Code first run in solve..fine_field restarts stage 1 on story shifts made by the old code: count_from for code stages
## Goal and scope

stale.count_from() moves an input first read in read..fine_field to read, because the story passes bake read..fine_field and a
bake from a snapshot keeps the snapshot's shifts. Code has no such rule: code_stage() of a module staged solve..fine_field by file
(42 modules today) restarts stage 1 at that stage on story shifts made by the old code. Existing on main.

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- Apply count_from() to code stages, or prove the story shifts do not depend on that code (and record why).
- Contract test in tests/test_bake_stale.py.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

Named checks: a new test: test_bake_stale.py (to be written by the fix: a code stage in solve..fine_field is moved by count_from like an input, so a story shift made by old code restarts the right stage).

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 9). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none

## Superseded 2026-12-17 (old bugs batch 18)

The planner this record changes is gone. 6826788b6d (2026-12-06, ADR 0273) deleted bake/stale.py (plan, keeps, probe, attempt,
count_from, code_stage) and bake/stage_bisect.py: every step runs in every release and replays from the piece store by its own inputs,
so no resume restarts a stage on story shifts made by older code. `git grep -n "count_from\|code_stage" -- bake tools tests` is empty.
Guard: tests/test_bake_needs.py forbids bake/stale anywhere in the tree.
