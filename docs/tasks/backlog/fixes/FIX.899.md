---
id: "FIX.899"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f95d00e10355 2026-12-18"
review: {"reviewer": "Bugfixing sweep 2026-12-24", "day": "2026-12-24", "sha": "d38933cfd401", "verdict": "land", "check": ["test_gate_tokens.py", "test_quick_gate_gate.py"], "source": "storage/topics/bugfixing-1223/sweep-oldest-50.md", "landed": "f95d00e10355 2026-12-18", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
stage: "shots"
implementers: ["old bugs pass 2026-12-17"]
---

# FIX.899 — Gate tokens: a FIFO in quick_gate.sh, at most 3 worktrees gating at once, 1 while a package gates
## Goal and scope

User, 2026-12-04: "go with fable recommendations 1-5" (Fable's exits3 review). Recommendation 4 (R5 in the review) has no ticket or
branch: at most three worktrees gate at once on the test machine, one while a package is in its own gates. A plain FIFO of gate tokens
in tools/quick_gate.sh, the limit a machine.conf key (`tools/machine.sh --show`), so each gate runs in minutes instead of ten gates
crawling with 25-minute waits per test. Related: keep the gate's place in the queue while the compile check runs (ask for the other
slots meanwhile, drop them on red), or run the compile check outside the slot count if memory allows (not measured).

Sources: <storage>/coordinator/FABLE-REVIEW-exits3.md :112-115 (R5) and :173-176 (rec 4: one Opus worker, 2-3 hours); leftovers item B13.
Recommendations 1, 2, 3 and 5 are done or running (DECISIONS.md). Text waiting on this: docs/COORDINATOR.md:40 ("stagger them by hand
until gate tokens exist (R5)") and FIX.877 ("until R5 exists"; the bake probe takes a Godot outside the gate's slots).

Fact and owner: new: the gate token count (machine.conf key), owner tools/quick_gate.sh.

## Acceptance

- quick_gate.sh takes a token from a FIFO before it starts; at most N (machine.conf, default 3) gates run at once; N drops to 1 while
  `godot_slot.sh --package-status` says a package runs; the queue place is kept during the compile check.
- A test (shell/Python) with fake gates showing order and the limit; the stale-token case (a killed gate returns its token).
- docs/COORDINATOR.md:40 and the FIX.877 line updated to say the tokens exist.

## Validation

The test above; one live round of 4 gates on arch. Lands alone (R3: landing tools never ride a fix package).

Named checks: a new test: test_gate_tokens.py (to be written by the fix: with fake gates, at most N run at once, N drops to 1 while a package gates, and a killed gate returns its token).

## Decisions and evidence

Proposed priority P2. Price S-M (2-3 h).

## Handoff / resume

Updated: 2026-12-04 (text only, from storage/coordinator/FABLE-LEFTOVERS.md)
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: one Opus worker builds the FIFO in tools/quick_gate.sh with its machine.conf key and test.
Blockers / unverified: none.

## Fix 2026-12-17 (old bugs batch 19)

Still real on 2026-12-17: quick_gate.sh had no limit on gates at once. Built: tools/lib/gate_tokens.sh, sourced by
quick_gate.sh. A gate files a token `<git common dir>/gate-tokens/<time><pid>` (pid and start time) and runs its Python and
Godot tests only while fewer than the limit of live tokens are older than its own: GATE_TOKENS (machine.conf key, default 3;
tools/machine.sh --show, docs/setup.md), 1 while `godot_slot.sh --package-status` says a package runs. It holds the token to its
end (the compile check too, so the queue place is kept), gives it back on exit; a killed gate's token (dead pid, or a pid
whose start time differs) no longer counts and is removed. Gates of landing tools (GATE_PHASE, GATE_MAIN_REF) and a package's
jobs (GODOT_SLOT_PACKAGE) take none. No token within GATE_TOKEN_WAIT (7200 s): exit 75. --record-main takes one too.
Tests: tests/test_gate_tokens.py (limit, machine key, FIFO, a waiter served when a gate ends, stale and reused-pid tokens,
one while a package runs) and tests/test_quick_gate_gate.py (a gate waits with no engine run; a package member takes none;
the stale token removed). Text updated: docs/COORDINATOR.md (no hand stagger), FIX.877's two lines, the manual.
Left for the coordinator: the live round of 4 gates on the test machine (ticket Validation), after landing alone (R3). No bake.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no look needed (a gate-token queue in quick_gate.sh), but the note says 'Implemented: nothing', so there is nothing to accept

Pictures:

## Refresh 2026-12-22

Landed 2026-12-17: f95d00e103, d38933cfd4. The verdict "failed" of 2026-12-19 judged the old line "Implemented: nothing" in the handoff, not the code. Open: the live round of four gates on the test machine and the named check (tests/test_gate_tokens.py). Reviewed before landing (the record did not say so): PASS (<storage>/ticket-analysis-1216/oldbugs-19-review.md).

## Independent review 2026-12-24 · d38933cfd401 · Bugfixing sweep 2026-12-24

- reviewer: Bugfixing sweep 2026-12-24
- day: 2026-12-24
- sha: d38933cfd401
- verdict: land
- check: test_gate_tokens.py, test_quick_gate_gate.py
- source: storage/topics/bugfixing-1223/sweep-oldest-50.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
