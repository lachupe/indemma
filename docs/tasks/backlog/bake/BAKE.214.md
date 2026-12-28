---
id: "BAKE.214"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "a rented gate names the sandbox tests as not run instead of red"}
topic_plan: "self"
fast_check: "tests/test_step_folders.py, tests/test_look_ahead.py"
deep_check: "landing gate on the rented machine"
implementers: ["Bake", "Bake worker", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "e4b57320c82d 2026-12-26"
landed_work: "e4b57320c82d"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.214 — Sandbox tests go red on a machine that forbids namespaces
## Goal and scope

Request: the user, 2026-12-25, to the bake improvements session: "less tests, faster tests, more stable tests".
Outcome: a gate on a machine whose kernel forbids bwrap namespaces no longer goes red on the sandbox tests; it names them as tests it could not
run, and says that they must pass on the test machine. On arch they run as today.
Depends on: none
Constraints: a test that did not run is never counted as passed, neither in the gate's line nor in its record; no list of test names by hand.

Cause: tests/test_look_ahead.py and tests/test_step_folders.py ask only whether bwrap is installed (`shutil.which("bwrap")`), not whether it can
start. On vast-9950x it is installed and every start ends with "bwrap: Creating new namespace failed: Operation not permitted". On 2026-12-26 this
turned the gates of BAKE.200 and BAKE.157 (twice) red, each repeated by hand on arch (one waited 10 min for a gate token).

Fact and owner: whether this machine can sandbox a step, new; the owner is the bwrap part of bake/step_folders.py

## Acceptance

- One function starts bwrap once with the same namespace options a step uses and answers whether it can; the tests of both files ask it, and a step still fails loudly without a working bwrap.
- Where it cannot start, the gate's line and gate-record.json name the modules or tests that did not run and the machine they still need; the landing check does not take such a record as a full pass.
- On arch no test of the two files is skipped.
- A planted fault (the function answers no on arch) shows the not-run line; a broken sandbox test still goes red on arch.

## Validation

tests/test_step_folders.py, tests/test_look_ahead.py, and one landing gate of the branch on the rented machine.

## Decisions and evidence

Results: storage/rented/results/perf-200-steps-at-once-1225-1226-091732-3413851 and perf-bake-157-1226-1226-095157-213370.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-26

fix/bake-214-1226 @ 3ebb021db4 delivered to af654083; rented gate PARTIAL (5 sandbox modules marked not run, must pass on arch); arch unit tests 286 OK, 0 sandbox skips.

## Note 2026-12-26

Review of 3ebb021db4: HOLD. Any module skipped as a whole would block landing on arch; two bwrap probes; a partial gate is still told as passed on the board. Review: storage/bake-review-1221/review-214.md

## Note 2026-12-26

fix/bake-214-1226 @ f2c1a0c2fd delivered to af654083 after HOLD fixes (exit 76 sandbox_skipped separate from exit 77 skipped, unified bwrap probe + timeout, single gate_verdict + result=partial, shared skip_without_sandbox); rented landing gate PARTIAL (37 passed, 5 sandbox_skipped).

## Note 2026-12-26

Fixes at f2c1a0c2fd read: sandbox skips have their own exit code 76 and record field, ordinary whole skips land again, one probe, the board hears partial. Rented gate PARTIAL as intended. Still needs a full gate on arch, after package nb1226.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
