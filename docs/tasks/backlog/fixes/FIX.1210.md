---
id: "FIX.1210"
kind: "fix"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_code_ran.py Spool green: a half-written spool line is not parsed and every line is joined once under forked writers"}
topic_plan: "self"
fast_check: "python3 -m pytest tests/test_code_ran.py -k Spool"
deep_check: "coordinator resume of bake1217i reruns step 7s clean"
landed: "2d07a3fd5890 2026-12-17"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
review: {"reviewer": "fresh reviewer (not named)", "day": "2026-12-17", "sha": "2d07a3fd58", "verdict": "land", "check": ["test_code_ran.py"], "source": "status board, message 98db0a36c99a, from Coordinator 219439df2a09", "landed": "2d07a3fd5890 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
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

Fast: tests/test_code_ran.py, class Spool (python tier). Deep: the coordinator's package resume of bake1217i.

## Decisions and evidence

Kept run `<storage>/tmp/bake-failed/20261217-051432-world`, step log `<storage>/bake-logs/20261217-045813-world/step7s.log`. Code: bake/shared/code_ran.py `_spool` (writer), `Run.hand_up` (owner calls `_join_spool` mid-run), `Run._join_spool` (reads all, splitlines, json.loads each `data` line). Filed by the coordinator; no fix proposed beyond the reader rule above.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch fix/1210-spool-race-1217 (the gated tip is in the hand-over line)
Implemented: `Run` keeps `joined`, the byte offset of the spool it has parsed. `_join_spool` reads from that offset, takes bytes up to the last newline, advances by exactly that and parses each line once (split on b"\n"). The final join in `__exit__` raises ValueError on a leftover partial line (a worker died mid-write). `_spool` raises OSError on a short write. No try/except, lock or per-worker spools (Fable, storage advice-2026-12-17 landing-and-spool-race.md).
Validation: tests/test_code_ran.py Spool: a whole line plus half a line then hand_up() (red before with the JSONDecodeError, green now; the first line is not merged twice); a partial tail at exit raises; a short write raises; 4 forked writers append 300 lines of 3 KB each while the owner loops hand_up(), every line joined exactly once. All four were red on the old code. Whole tests/test_code_ran.py green; test_bake_replay_keeps, test_bake_needs, test_cave_shell_store green. `python3 -m bake.needs`: no step woken (runner code in bake/folders.json).
Next action: the coordinator lands it, then resumes bake1217i on its kept run (deep check: step 7s reruns clean).
Blockers / unverified: the deep check (resume of bake1217i at step 7s) is the coordinator's; not run here (no bake on this machine).

## Independent review

Reviewer: a fresh reviewer, 2026-12-17. Judged SHA: 2d07a3fd58. That is the landed commit. Verdict: LAND. Original: status board, message 98db0a36c99a, from Coordinator 219439df2a09.

## Independent review 2026-12-17 · 2d07a3fd58 · fresh reviewer (not named)

- reviewer: fresh reviewer (not named)
- day: 2026-12-17
- sha: 2d07a3fd58
- verdict: land
- check: test_code_ran.py
- source: status board, message 98db0a36c99a, from Coordinator 219439df2a09
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
