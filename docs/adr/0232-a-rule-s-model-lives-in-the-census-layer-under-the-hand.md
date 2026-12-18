# 0232 — A rule's model lives in the census layer, under the hand
Status: accepted, revised in part by 0416
Date: 2026-12-03   Decided by: the user via the coordinator (Fable decides while the user is away)
Tags: houses, models, hand, overlays   Tickets: FIX.797, FIX.849, FIX.850, FIX.851

## The user's words
> Ok, i am out, fable is decider for complicated things. Do not pause or reduce parallel work - no need. Just push for stabilization as hard as possible. CLose unfinished work when needed for stability, fix root causes. Improve exits handling and hand edits and objects assignments

(2026-12-03, the night the decision was taken; the decision itself is Fable's review, confirmed by the Coordinator: "H1: the 311 rule-chosen
model lines (111 space + 223 room minus the dropped) are not hand choices, and ADR 0216 doesn't cover them. ... Move them to a census layer
..., written by house_waves and read by the one chooser below a hand line and above the words. Then hand.model means only the user's lines,
and test_every_model_line_says_who_chose_it checks `by` against a closed list ... Pictures don't move.")

## Context
FIX.797 step 2 and the restore of 2026-12-03 put the models tools/house_waves.py had chosen (223 room `house_model` lines, 111 space `model`
lines) back into data/overlays/layout_hand.json to keep the pictures, under ADR 0216's "never drop hand crafted models". Those lines were
never a person's choice, yet in the hand layer they beat the one chooser as "hand". 14 legend homes' models (tools/house_spaces.py
write_apart()) sat there too, under the user's "legendhome" words, which asked for a legend home and not for that model.

## Decision
- A model a rule chose lives in data/overlays/house_census.json (OverlaySchema.HOUSE_CENSUS_LAYER), in MapOverlay.DEFAULTS right under the
  hand layer and over readings.json, with the hand layer's field names: a hand's model wins field by field, the census's wins over the one
  chooser (DoorLook.building_model() answers only where neither says).
- (Revised by ADR 0416: tools/house_spaces.py writes census lines too, through write_census(), and the census may grow.) tools/house_waves.py write_census() is its one writer; the census only shrinks (a line goes when the chooser reaches its look, a hand names
  a model, or its building becomes a place of its own).
- The hand layer holds the user's model lines only: tools/place_by_hand.py who_chose() answers from a closed list (`by`, a MAPEDIT or FIX id,
  the user's words; a rule's words never), and write_layer() refuses a model line with no answer.
- ADR 0216's "hand-chosen" is a person's line; a census line is a rule's and may be removed by the rule that owns it.

## Why
"The hand wins" must protect the user's choices, not a rule's output (Fable, 2026-12-03); and the pictures must not move while the chooser's
own looks catch up, type by type.

## Consequences
- 223 room and 102 space models moved (pictures unchanged: the H1 probes), 23 space lines the chooser draws alike were dropped.
- FIX.736's wave_written()/waves_model(), which told a rule's model from a hand's inside the hand layer, are deleted.
- The rest of the rule output in the hand layer (flags, wave space lines, joins) is FIX.850.

## Sources
FIX.797 (slice H1); docs/contracts/facts.json rows hand.model and building.census_model; the H1 plan and proofs, <storage>/houses-sides-1202/h1/.
