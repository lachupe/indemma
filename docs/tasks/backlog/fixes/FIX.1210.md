---
id: "FIX.1210"
kind: "fix"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1210 — The code-ran spool is read while forked workers still write it: a half-written line fails the step
## Goal and scope

Request: Coordinator note a92a62278600 (2026-12-17 05:18): package bake1217i (FIX.1173) failed in its release bake at step 7s with json.decoder.JSONDecodeError (unterminated string) in bake/shared/code_ran.py `Run._join_spool`, reading a half-written `data<TAB>` line from the code-ran spool. "Fix at the reader: consume complete lines only and keep the offset, not a try/except."
Outcome: a record's spool is joined so that no reader ever parses a line a forked worker has not finished writing. `Run.hand_up()` calls `_join_spool()` in the owner process while the step's forked workers still append to the same file with `_spool()` (os.write, O_APPEND); `_join_spool()` reads the whole file from offset 0 each time and parses every line, the partial last one included. The reader takes only complete lines and remembers where it stopped, so each line is joined once. Excluded: retries, try/except around json.loads, or a lock that serialises the workers.
Depends on: none. Blocks: a reliable resume of bake1217i (job resume-bake1217i) and any package that re-runs a forked step (7s).
Constraints: AGENTS.md principle 1 (remove the class at its source); FIX.982 (story cache reads the same spool, keep its "shifts read back" behaviour).

Fact and owner: `tools/facts.py who bake/shared/code_ran.py` before coding.

## Acceptance

- A unit test forks writers that append long `data` lines while the owner calls `hand_up()` repeatedly; every line is joined exactly once and no decode error occurs.
- `_join_spool` reads from the remembered offset, not from 0 (the whole spool is not re-parsed on every hand_up()).
- Step 7s of the kept run reruns clean (the package resume, not a worker bake).

## Validation

Fast: the new code_ran spool test (python tier). Deep: the coordinator's package resume of bake1217i.

## Decisions and evidence

Kept run `<storage>/tmp/bake-failed/20261217-051432-world`, step log `<storage>/bake-logs/20261217-045813-world/step7s.log`. Code: bake/shared/code_ran.py `_spool` (writer), `Run.hand_up` (owner calls `_join_spool` mid-run), `Run._join_spool` (reads all, splitlines, json.loads each `data` line). Filed by the coordinator; no fix proposed beyond the reader rule above.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: an owner takes it (bake shared code)
Blockers / unverified: whether a single os.write of a long line can also land in two parts is not checked; the reader rule covers both.
