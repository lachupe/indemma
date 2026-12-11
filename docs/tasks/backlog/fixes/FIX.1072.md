---
id: "FIX.1072"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1072 — under_bridge_smoke red on main since pkg25: bridge 5012's linked way end has no reach and no beside_deck
## Goal and scope

Found 2026-12-11 by the Reminder processor session (asked by the Coordinator), run alone on main ab0840cb51 about 08:00:
tests/under_bridge_smoke.gd is red on the current bake. It was green in main's map record at 9e61949508 (before pkg25), so
pkg25 (its code or its bake) made it red.

Failing checks (verbatim, <storage>/tmp/ub-main-0803.log):

- `SCRIPT ERROR: Invalid access to property or key 'reach' on a base object of type 'Dictionary'` at reach_of
  (src/shared/map/way_shape.gd:65).
- `FAILED CHECK: A way down from a bridge whose words name no hatch is a ladder beside the deck` (way_said climb, "the
  eastern bank looks easy enough to climb"; the anchor is stairs, placed_by described, no beside_deck).
- `FAILED CHECK: Its stairs stand beside the deck, both ends` (column 5375, placed_by linked, drawn_here false, no reach,
  no beside_deck).

Owned paths: the way rules that place a bridge's ways (bake/ways/way_rules.gd: the deck and bank branch sets beside_deck;
the linked end), bake/way_records.py (the shipped record), src/shared/map/way_shape.gd (the reader).

Fact and owner: a way end's reach and its place beside a deck: `tools/facts.py who way` (the fixing branch names it).

## Acceptance

- under_bridge_smoke is green on a bake of the fixing branch with no check removed.
- Every way end the client reads has the keys its reader needs (or the reader's contract says which ends carry them),
  checked by a rule over the whole ways file, not for bridge 5012 alone.

## Validation

under_bridge_smoke by name; a Python rule test over the way records; quick_gate. The fix changes bake output: it lands
with a package bake.

## Decisions and evidence

- FIX.887 is another under_bridge flake (a walking figure dipping under the deck), not this.

## Handoff / resume

Updated: 2026-12-11 CET (Bug Fixes)
Commit: none (ticket only)
Implemented: nothing.
Next action: find which pkg25 change dropped the bridge's bank branch for these ends.
Blockers / unverified: none.
