---
id: "FIX.250"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.250"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.250 — Stale code text the D6 docs writers found (notices, help, comments, docstrings)

## Closing evidence

Closed 2026-10-29 as done: 9c899252f is on main. Triage 2026-10-29 (critic-tickets TS-11).

## Goal and scope

The "code text to fix later" list at the end of docs/tasks/optimize/D6.md: notices, help, comments and docstrings that
no longer match the code. Text only, no behaviour. Skipped on purpose: tests/fixtures/ledge_hand.json and the
`_comment` string at relief_read.py:2757 (data written to outputs), the "MMapper does not trade yet" refusal
(asserted by keeper_card_smoke), the SKILL.md `nice -n 19` (not in the named list).

## Acceptance

- Each edited text states what the code does. No behaviour change.

## Validation

fight_keys_smoke, key_layers_smoke, live_capture_smoke, menu_smoke, input_routing_smoke via tools/quick_gate.sh.
The edits to surface_bake.py, planes_faces.py and bake/verify.py change height_quick_world.sh's stamp: one
quick-world rebuild after landing.

## Handoff / resume

Updated: 2026-10-21
Next action: land.
