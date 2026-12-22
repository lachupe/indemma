---
id: "FIX.875"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "41c87e675114 2026-12-19"
proven: "2a78a48a8da6 2026-12-19 test_input_guards.py"
closed: "2026-12-19"
---

# FIX.875 — Input guards: plain sys.exit and SystemExit guards in bake/ join the contract (each in GUARDS or an allowlist with a reason, ratchet down)
## Goal and scope

tests/test_input_guards.py holds only refusal CLASSES (SystemExit subclasses under bake/). Plain `sys.exit("...")` / `raise SystemExit("...")` input guards (bake/knowledge.py load_relief and load_layer, bake/readings.py read_reading_facts, bake/spaces.py found_bake, which is in GUARDS by hand) are not held: a new stage guard written that way joins nothing and no test fails (Fable's review of fix/prebake-probes-r4, F5; storage coordinator/FABLE-prebake-r4.md).
Owned paths: tests/test_input_guards.py, tools/input_guards.py. No bake module edit (that would stale the bake).

Fact and owner: none (a test of the preflight's list).

## Acceptance

- The test lists every module under bake/ that calls sys.exit or raises SystemExit with a message outside `main()`; each is in tools/input_guards.py GUARDS or in a short allowlist with its reason (e.g. "covered by preflight map-bound", "not an input guard").
- The allowlist is a ratchet: it only shrinks.

## Validation

tools/quick_gate.sh; no bake.

Named checks: tests/test_input_guards.py asserts that every bake module with a plain sys.exit or SystemExit guard is in GUARDS or a shrinking allowlist.

## Decisions and evidence

Filed from fix/prebake-probes-r4 (ADR 0241), 2026-12-04.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: 0b0a74f425 (fix/875-input-guards-contract-1217)
Implemented: `tests/test_input_guards.py` `PlainExits` ratchet + `NOT_INPUT_GUARDS` allowlist; `bake.json heights.readings` guard added to `tools/input_guards.py` `GUARDS` with pass/refuse tests.
Validation: `tests/test_input_guards.py` (11/11), `quick_gate.sh --landing` PASSED (80 Python modules, 0 failed), `handover_check.sh` ok, independent review Verdict LAND.
Next action: coordinator landing (`PLEASE LAND` message `18f259f77001`, report `ede7f48a98f3`; no bake needed).
Blockers / unverified: none
