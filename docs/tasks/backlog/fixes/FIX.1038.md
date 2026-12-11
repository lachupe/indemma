---
id: "FIX.1038"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "96fe53bab999 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1038 — A red that main shares does not block a branch's gate; quick_gate with named tests runs only them
## Goal and scope

Found by the coordinator on 2026-12-09/10: while main's world-reading tests were red (they waited for the bake
package), a client-only branch could get no passing gate record. `tools/quick_gate.sh` counts such a red as "waiting
for the bake" only when the branch itself needs a bake, so a branch that touches no bake input failed on reds it
could not have caused, and nothing of the client could land through `tools/land.sh` until the bake package had
landed. The same night `tools/handover_check.sh` refused a branch whose one red main shared, with "no stored result
of main to compare with" (feat/status-graph-583, tests.test_front_stairs). And `tools/quick_gate.sh NAME...` adds the
named tests to the full pick instead of running only them.

Wanted, one rule in one place: a red is the branch's only if main at the branch's base does not have it. The gate
knows main's result for that commit (stored by the landing that made it, or run once and kept) and reports a shared
red as shared, with a pass for the branch; the hand-over check reads the same record. `quick_gate.sh NAME...` runs
the named tests and nothing else, and says that its record is not a full gate.

Owned paths: `tools/quick_gate.sh`, `tools/gate_results.py`, `tools/handover_check.py`, `tools/land.sh` (landing
tools: lands alone, between packages). Beside PERF.80 and PERF.82.

Fact and owner: none new.

## Acceptance

- A branch that changes nothing a red test reads gets a passing gate record while main has that red; the record
  names the shared reds.
- A red main does not have still fails the branch.
- Main's result for a commit is stored once and read by the gate and by the hand-over check; neither guesses.
- `quick_gate.sh NAME...` runs only the named tests; its record cannot stand for a full gate at a landing.

## Validation

The gate tools' Python tests with a scratch repository whose main carries a planted red; the quick gate.

## Decisions and evidence

- The coordinator's report, 2026-12-10 00:40; this session's hand-over of feat/status-graph-583 @ 50d81233f2 with
  one red main shared.
- Raising no ratchet and parking no test is part of the rule: a shared red is reported, never hidden.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: uncommitted on `fix/1038-shared-reds`. Git could not create the worktree index lock on the read-only filesystem.
Implemented: the gate records one verdict using main's exact stored result at the merge base. A red matches by its full
test name, with the existing check for different failure details still in force. Handover and landing use that verdict.
Positional test names run alone and produce a partial record. A landing can still add tests to its normal gate with
`--tests`. Before- and after-bake records are scoped to their respective landing phases.
Validation: `tests.test_gate_results`, `tests.test_handover_check`, `tests.test_quick_gate_gate`, `tests.test_landing`,
`tests.test_gate_auto`, and `tests.test_tools_conventions` passed by unittest. Gate and landing checks used scratch
repositories, stored results made for the tests, and a stand-in engine.
Next action: run a full gate in the coordinator's landing window. Older records without gate scope require a fresh gate.
Blockers / unverified: the real gate, Godot, bakes, and real landings were outside this worker's validation scope.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (96fe53bab9 2026-12-10 FIX.1038: a red is shared only when main's result for the branch base ); not re-verified by picture.
