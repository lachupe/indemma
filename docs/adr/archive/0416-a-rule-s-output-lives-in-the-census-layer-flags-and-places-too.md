# 0416 — A rule's output lives in the census layer, flags and places too
Status: superseded by 0487
Date: 2026-12-17   Decided by: the user
Tags: houses, hand, overlays   Tickets: FIX.850, FIX.797

## Evidence
The user, 2026-12-17, asked where the rule output still in data/overlays/layout_hand.json should go (FIX.850, "User decision 2026-12-17"),
chose the option:
> Census layer (Recommended)

offered as: "Move it to house_census.json, field by field. The merged result stays the same, so pictures should not change. Amends ADR 0232:
the census layer gets a second writer and may grow."

## Context
ADR 0232 moved the models a rule chose out of the hand layer into data/overlays/house_census.json. The rest of the house rules' output stayed
in the hand layer, where "the hand wins" protected it as if a person had chosen it: 250 rooms' `house_in_place` flags
(tools/house_spaces.py), 110 wave space lines ("FEAT.271 wave N, by rule") and the `house_join`/`add` of join rows. Some of those lines also
carry a person's fields (space:a-prison-cell's FIX.793 S2a walls note; rooms with a hand's position or size beside the flag).

## Decision
- Every field a house rule writes lives in the census layer (OverlaySchema.HOUSE_CENSUS_LAYER, right under the hand layer), moved field by
  field: a person's fields stay on the hand line, the rule's go down. The merged overlay is the same before and after, so nothing drawn moves.
- The census file keeps one writing function, tools/house_waves.py write_census(); tools/house_spaces.py writes its fields through it
  (a second writer of census lines, revising ADR 0232's "house_waves is its one writer"). The census may grow: ADR 0232's "the census only
  shrinks" no longer holds.
- The hand layer refuses a rule's field: tools/place_by_hand.py write_layer() refuses `rule_fields()` (today a room's `house_in_place`) as
  it refuses a model line with no person's answer (who_chose()).

## Why
The user's choice above: "the hand wins" must protect a person's lines only (ADR 0232's reason), and the pictures must not move.

## Consequences
- Slice 1 (FIX.850, 2026-12-17): the 250 rooms' `house_in_place` flags moved (house_waves.py --census-move); house_spaces.place_in_place()
  writes them into the census; facts row building.census_in_place. Merge proof: every room and space of the shipped stack identical.
- Still in the hand layer: the wave space lines and the join rows' `house_join`/`add`. Their move needs every reader of the hand layer's
  `spaces` alone (bake/land/house_solve.py lines(), bake/inputs/space_records.py, bake/side_pieces/side_houses.py and the others FIX.850
  names) to read the census under it first, so a later slice of FIX.850; RULE_FIELDS grows with it.
- Revises ADR 0232 in part (its one-writer and only-shrinks clauses).

## Sources
FIX.850 (its User decision and Handoff); ADR 0232; tools/house_spaces.py, tools/house_waves.py, tools/place_by_hand.py; docs/contracts/facts.json
rows building.census_model, building.census_in_place, hand.model.
