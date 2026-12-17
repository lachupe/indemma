---
id: "FIX.899"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
