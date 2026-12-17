---
id: "FIX.875"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Decisions and evidence

Filed from fix/prebake-probes-r4 (ADR 0241), 2026-12-04.

## Handoff / resume

Updated: 2026-12-17 (CET), old bugs batch 18
Commit: fix/875-input-guards-contract-1217
Implemented: tests/test_input_guards.py PlainExits: every top-level function under bake/ that calls `sys.exit(message)` or raises
`SystemExit(message)` outside a `main()` is called by a guard of tools/input_guards.py GUARDS (the guard's own names in its module and
what they call there) or named in NOT_INPUT_GUARDS with its reason; an entry whose function no longer exits fails until removed, so the
list only shrinks. New guard: `bake.json heights.readings` (bake.land.readings.readings_settings on data/world/bake.json, stage solve).
The rest are listed with reasons: outputs of earlier release steps in the store (load_relief, load_layer, read_reading_facts), output
checks, command-line arguments, census and proof tools, the map lineage (preflight map-bound runs it). No bake module edited.
Validation: python3 -m unittest tests.test_input_guards (11 green); tools/input_guards.py ok (6 guards)
Next action: land
Blockers / unverified: none
