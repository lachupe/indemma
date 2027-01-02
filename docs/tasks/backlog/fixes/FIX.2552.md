---
id: "FIX.2552"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "rock-review", "model": "opus", "day": "2027-01-02", "sha": "edbf95698b", "verdict": "land", "check": ["test_side_pieces.py"], "remaining": "test_fact_owners in the joined tree (the pack's gate); after the bake, views of rooms 105228 and 116915: no growth on the bridge sides, and 116915's model draws its rails. Expected warnings from this rule: side_no_row +5, side_left +27.", "source": "storage/topics/bugfix-0102/rock/review-0102.md", "topic": {}, "recorded_by": "unregistered"}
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

## Work, 2027-01-02 (bugs-rock)

Branch fix/rock-span-sides-0102 @ edbf95698b, cut from mapedit/rock-bake-0102 @ 518ecc0f6b; needs the bake. Rule: a closed side stated open by the bridge, with no closer of its own on either face, gets no piece unless it is a kit piece, in the world and in every frame (side_small.py bridge_open_sides(), held open on purpose by side_pieces.py prepare()). Matched against the sides laid offline: 889 pieces go on 30 sides, 18 sides with kit pieces stay. Check: test_side_pieces.py, test_a_side_open_by_a_bridge_gets_no_growth_in_any_frame. Still open: the full side stage before and after (queued, the review makes landing depend on it), a view of 105228 and 116915 after the bake. Separate fault, not fixed here: 3475/17312 is stated open by a bridge although the bridge catalogue lists both rooms as not_decks.

## Independent review 2027-01-02 · edbf95698b · rock-review

- reviewer: rock-review
- model: opus
- day: 2027-01-02
- sha: edbf95698b
- verdict: land
- check: test_side_pieces.py
- remaining: Before the bake is released: full side stage before and after, row by row, only the 31 listed sides lose pieces, 18 kit sides and all else identical. After it: views of 105228 and 116915 (does its model draw rails?)
- source: storage/topics/bugfix-0102/rock/review-0102.md
- recorded_by: unregistered

## Independent review 2027-01-02 · edbf95698b · rock-review

- reviewer: rock-review
- model: opus
- day: 2027-01-02
- sha: edbf95698b
- verdict: land
- check: test_side_pieces.py
- remaining: test_fact_owners in the joined tree (the pack's gate); after the bake, views of rooms 105228 and 116915: no growth on the bridge sides, and 116915's model draws its rails. Expected warnings from this rule: side_no_row +5, side_left +27.
- source: storage/topics/bugfix-0102/rock/review-0102.md
- recorded_by: unregistered
