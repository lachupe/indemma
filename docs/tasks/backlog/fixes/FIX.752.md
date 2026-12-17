---
id: "FIX.752"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.752 — Bridge decks with a way out across the span: the rail runs on and no arm leads off (Durin's Chimney)
## Goal and scope

The user, 2026-11-18, at both ends of the bridge over Durin's Chimney on Hwain's Way (MAPEDIT.987 at 37896, MAPEDIT.988 at
37894): "this bridge has to have north exit too". Both rooms are deck spans (data/props/bridges.json: stone_arch, role span,
`bridge:stone@east`) with ways west, east AND north (north onto the ledge rooms 94997 and 37895, one cell north in Moria's frame).

Cause (a rule, not the two rooms): `PropSlots.span_slot()` (src/runtime/rooms/prop_slots.gd) lays a straight deck along the
axis with more ways and turns an L (`turn_slot()`) only for exactly two meeting sides; a room with three sides (a T) gets the
straight deck, and `deck_openings()` opens the rail only for a way DOWN beside the deck. So a compass way across the span has
its rail run on and no deck reaching it: the way is drawn shut, and between the deck's edge and the cell's side there is air.

Fix: a deck room with a way out across its span gets an arm to that side (as the L's short arm, `on_deck()` and the rail
builders in src/runtime/bodies/object_bridges.gd reading it) and its rail left open where the arm joins (`rail_runs()`/
`edge_posts()` already cut openings). One rule for every deck style; a census of deck rooms with a way across the span.

## Acceptance

- Every deck room's compass ways are reached from the deck: no rail across a way out, no air between the deck and the side.
- 37894 and 37896 show the way north onto the ledge (MAPEDIT.987, 988).

## Validation

A census of deck rooms (bridges.json `rooms`) whose ways are on three or four sides; pictures of 37894, 37896 and one wooden deck.

Named checks: tests/test_bridge_deck_sides.py asserts that every deck room's compass ways are reached from the deck, with no rail across a way out.

## Decisions and evidence

Found by map-edit worker mapedit/place-exits-1201 (2026-12-01) while triaging MAPEDIT.987 and 988. Runtime only (no bake input).

## Handoff / resume

Updated: 2026-12-01
Next action: the census, then the arm in span_slot().
Blockers / unverified: none

## Capture

Capture rooms: 37894, 37896
Look from the east at the deck and the way north onto the ledge.
