---
id: "BAKE.136"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.618"]
owner: "unassigned"
---

# BAKE.136 — Static checks for constructors, methods and calls on objects in bake calls (type checker per ADR 0220?)
## Goal and scope

Bake reshaping, 2026-12-14: "tests/test_bake_call_arity.py does not check constructors, methods or calls on objects (by design; would need type inference): decide whether a real checker (pyright/mypy, a test-only tool per ADR 0220) is wanted".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- A decision: a type checker (pyright or mypy) run as a test-only tool over bake/ (and tools/world_bake.py), or the arity test stays the only check.
- If yes: the checker is pinned and installed as a dev tool (never shipped), runs in the gate on bake/, starts with a ratchet at today's count (rises only by the user's word), and the ADR records it.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

## Decisions and evidence

- tests/test_bake_call_arity.py `BakeCallArity` (:430-445) checks that every call of a bake module function fits its signature, over bake/ and tools/world_bake.py (`SCANNED`, :8), by AST name binding through imports and aliases; it refuses calls into functions behind an unknown decorator (:444-445).
- Constructors, methods and calls on objects are out of reach without type inference.
- docs/adr/0220-addons-only-for-debugging-and-testing.md allows a tool that helps test if it never ships, needs no editor, and runs Godot only through tools/godot_slot.sh; it names no Python type checker.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more
