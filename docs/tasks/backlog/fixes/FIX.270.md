---
id: "FIX.270"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.270"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.270 — place_by_hand.py --force keeps the fields a spec does not name (rooms, note, floor, name)
## Goal and scope

`tools/place_by_hand.py apply --force` over a space whose fields came from retired Pandora (plain hand-layer fields now,
FEAT.109; seen on space:entrance-to-an-angmar-burial-mound, MAPEDIT.79) deleted the fields the spec does not state (rooms,
note, floor, name): the "put back" step (keep_dropped()) was skipped under --force. Now an apply keeps every field the
spec does not name; --force still takes the entries and geometry the spec states or a hand added over them (frame ...) and
the spec's own dropped lines. `drift` (which applies with force to find the disagreement) is unchanged.

## Acceptance

- A space or room line with rooms, note, floor and name keeps them under apply and apply --force.
- tests/test_place_by_hand.py passes, with test_force_keeps_the_fields_a_spec_does_not_name.

## Validation

python3 -m unittest tests.test_place_by_hand: 11 tests OK.

## Handoff / resume

Updated: 2026-10-24
Commit: branch fix/hand-small
Next action: none

Reconciled 2026-10-31 (arch agent): landed on main in adc119aa1 (Merge fix/hand-small); status set to done.
