---
id: "FIX.1072"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a216bab89837 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1072 — under_bridge_smoke red on main since pkg25: bridge 5012's linked way end has no reach and no beside_deck
## Goal and scope

Found 2026-12-11 by the Reminder processor session (asked by the Coordinator), run alone on main ab0840cb51 about 08:00:
tests/under_bridge_smoke.gd is red on the current bake. It was green in main's map record at 9e61949508 (before pkg25), so
pkg25 (its code or its bake) made it red.

Failing checks (verbatim, the storage folder's ub-main-0803.log under tmp):

- `SCRIPT ERROR: Invalid access to property or key 'reach' on a base object of type 'Dictionary'` at reach_of
  (src/shared/map/way_shape.gd:65).
- `FAILED CHECK: A way down from a bridge whose words name no hatch is a ladder beside the deck` (way_said climb, "the
  eastern bank looks easy enough to climb"; the anchor is stairs, placed_by described, no beside_deck).
- `FAILED CHECK: Its stairs stand beside the deck, both ends` (column 5375, placed_by linked, drawn_here false, no reach,
  no beside_deck).

Owned paths: the way rules that place a bridge's ways (tools/found_gd/ways/way_rules.gd: the deck and bank branch sets beside_deck;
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

Updated: 2026-12-11 CET (Bug Fixes worker)
Commit: 911b2e00e9 (fix and rule tests) on fix/bridge-way-reach; this ticket update on top.
Implemented: cause is ad9f0d80e3 (FIX.1032, pkg25): WayRules.stacked() took a room of the same frame and storey whose rectangle
overlaps and whose floor is a level up or down as the room above. LayoutLand.place_under_bridges() seats a river in its bridge's
cell a level under the deck, so every bridge pair became stacked: placed_own() skipped the deck branch, the river's way up went to a
corner and the deck's way down linked to its column as an arrow (no beside_deck; no reach, as WayHeights.drawn() gives arrows none:
the record was self-consistent, the reader's contract is right). Fix: stacked() is false for a deck pair (deck_pair()), and
placed_own() reads deck_pair() without the `"" if over` guard. Fact way.vertical (bake/steps/bake_ways.gd).
Tests: tests/way_piece_rooms_smoke.gd deck_over_river() (made-up river under its deck; red before, green after);
tests/test_way_records_contract.py StoredEnds (whole ways file: every drawn end carries reach and foot_by, every linked end names its
column). under_bridge_smoke run on the live rules (a scratch copy of data/world without the way records): before the fix the same
three reds as main; after it every ways check passes. quick_gate PASSED at 911b2e00e9, new_reds [] and bake_reds [], needs a bake
(ways and the stages after it).
Next action: land with a package bake; then under_bridge_smoke by name on that bake.
Blockers / unverified: under_bridge_smoke's "parapet left open by the landing" check reads the view's anchors from the records, so it
was not green on the records-less copy; it needs the package bake. Seen, not fixed (ticket candidate): room_ceiling.gd reads
WayShape.top_of() of any exit:up, arrows included (7 up arrow ends with no reach on main's bake), and WayShape.hatch() reads reach for
any up end.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a216bab898 2026-12-11 FIX.1072: handoff (cause ad9f0d80e3, fix, tests, gate)); not re-verified by picture.
