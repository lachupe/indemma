# 0425 — A named house model is scaled evenly to fit inside its drawn box
Status: accepted
Date: 2026-12-17   Decided by: the user
Tags: houses, models, placement, bake   Tickets: FIX.935

## Evidence
The question, 2026-12-17: "at room 1880 a hobbit stone cottage model is 15.7 m deep but its room's box is only about 8 m deep, so
after un-squashing it, the cottage's front pokes 0.4 m past the doorway into the room outside. How should such an oversized house
model fit its box?"

The user's answer: "Scale to fit box (Recommended)": "Scale the model evenly so its longer side fits the box (min of width/depth): the
cottage gets smaller but stays in proportion and inside its room. One rule for every named house."

## Context
A house model named by its building's roof (roof.house.model) was scaled alike every way to cover its rooms' drawn box
(MapRoof.build_turf_model(): the larger of across / width and deep / depth), so a model whose proportions differ from the box's
overhung it on the short side. Under a stretched lid that overhang was hidden by squashing the model (FIX.935 cause 2); once the
squash was removed, the Hobbit_Stone_Cottage over 1880 stood past the way's window and walled it.

## Decision
A named house model stands at one uniform scale, the smaller of across / width and deep / depth of its rooms' drawn box (the drawn
rooms themselves, not grown by Smial.WALL_OUT: the way's window sits on the drawn edge, and the user's "inside its room"), so the
whole model stands inside its room, in its middle; no taller than one storey (SmialModel.house_scale()). One rule for
every named house: SmialModel.named_fit() in the game, bake/planes/building_size.py named_fit() in the bake (the house pads and the
model's side boxes), kept equal by tests/fixtures/parity/named_fit.json (facts row house.model_fit). The scale is not stamped by
the found step: a named house whose record has no front has its turn guessed when the game draws it (MapRoof.entrance() from the
cells present), and the turn decides which side of the model meets which side of the box.

## Why
The user's answer above: the model keeps its proportions and stays inside its room.

## Consequences
- The models no longer cover the whole box on their long side; ADR 0215 item 4 applies there (the land's course closes a side the
  model does not cover).
- The bake's pads and model side boxes shrink with the model: a bake is needed for the land and sides to match.
- No ADR set the old cover fit (it was build_turf_model()'s own); this record applies ADR 0215's "the largest that fits" to a named
  model over its drawn rooms. The pool's smial models (no name) keep their cover rule.

## Sources
FIX.935; src/runtime/rooms/smial_model.gd, src/runtime/rooms/map_roof.gd, bake/planes/building_size.py.
