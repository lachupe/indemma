---
id: "FIX.2552"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2552 — Hedges hang in the air beside a bridge that stands in a place of its own
## Goal and scope

Outcome: nothing grows on the open sides of a bridge, in the world or in a place of its own.
Fact and owner: bake/side_pieces/side_pieces.py (bridges_of, deck_sides)

## Request and cause 2027-01-02

Capture rooms: 105228, 105229

Request: MAPEDIT.1859, "bushes hang in the air at 105228".
Cause, read from the live world: side_pieces.bin holds 30 thickets and their tufts in frame space:rivendell-2 on two sides of 105229 (piece edges 30010 and 30021), at the height of its deck and up to half a cell from it, over the court below. The side records say why these sides are open: `open_by` "bridge". They carry the accent "hedge" from the words "dense, green hedges which grow on both sides of the pathway". The bridge's own model (built_model garden_curve) already has these hedges as its rails.
The side stage keeps a bridge's sides clear through bridges_of(), which reads the bridges and decks of heights.json `fixed`. That list holds the world's bridges only. A bridge in a place of its own is not in it, so its sides are closed with growth as any other room's.
Rule to hold: a side whose record is `open_by` "bridge" gets no piece, in every frame. The bridge draws its own rails.

## Acceptance

- No side piece stands on a side open by a bridge, in any frame.
- At 105228 and 105229 only the bridge's own hedges are seen.

## Validation

A rule test over the side stage on a bridge in a local frame; one view of 105228 after the bake.
