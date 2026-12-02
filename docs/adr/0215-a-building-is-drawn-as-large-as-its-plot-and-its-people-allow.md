# 0215 — A building is drawn as large as its plot and its people allow; far off it shrinks as the trees do
Status: accepted
Date: 2026-12-02   Decided by: the user (via the coordinator; the design by Fable at the user's word)
Tags: houses, models, distance, folk   Tickets: FEAT.271, FIX.797, FEAT.455

## The user's words
> We need to do a census on icon models. If the fit the size criteria (which need to be defined!) or no.
> ...
> For dimensions everything is important - actual proportions required for this building, sides ratio, so that scaled up it would cover the sides, height.
> If some building is used for squeezed in room or cannot take the whole room, it MUST place fences, walls, sides where it does not cover the exits.

On the three open choices of the criteria draft (2026-12-02):
> I don't know. Let fable analyse this and design the best solution
(one share for every kind or ADR 0085's shares by kind)
> As mentioned before - probably should depend on culture indeed
(the door's ceiling, 3.3 or 3.6)
> They need to scale down about as the forests do
(a floor on the far size)

Earlier, on the houses: "it shouldn't take the whole room. My hope was probably, that it will take enough to make it visibly obvious
that you cannot pass there. If there is no opening or door."

## Context
The census of 76 icon models against the draft criteria (15 fit under ADR 0085's shares by kind, 40 at one share of 0.8, the rest
failing mostly on a far size that made small houses dots). Fable's design reads both and the code.

## Decision
1. Near: one rule for every kind. A building's model is scaled alike every way to the largest that fits 0.8 of its plot across and
   deep, no taller than its storeys allow (0.8 of a room at most) and its door no taller than its people's door. Kind picks the
   model, never the size. A hand's size the user wrote still wins (MAPEDIT.623); the land still shrinks it (ADR 0163).
2. The door and the storey come from one table by people, data/folk_sizes.json (facts row `folk.sizes`): a factor k on the mannish
   storey and roof, a door's least and most by people. 3.3 is the mannish door's most, 3.6 the elven's; a hobbit's house is small
   because its door is. FEAT.455's storey for trolls is a row of it.
3. Far: a building shrinks with the distance dial as the trees do (the tree class's size_far), with no floor and no hold for the
   building the figure stands by; t is measured to the nearest point of its box.
4. Where the model does not cover a side, the land's course (fence, hedge, wall) closes the rest (side.taker_spans, T0).

## Why
The user's answers above; one rule keeps the ratio between a hut and a hall that the models already have, and one table keeps a
people's door and storey in one place for houses and caves alike.

## Consequences
- Supersedes ADR 0085 item 3 (sizes by kind: hut 0.45 ... hall 0.8).
- Slice 1 (this record's landing): the table and its readers (bake/folk.py, src/shared/core/folk_size.gd); cave_shell's FOLK_SIZE and
  SmialModel's door and house caps read it with today's numbers. Nothing drawn changes.
- Next slices (Fable's design, storage plan houses-sides-1202 fable-size-design.md): the near rule in the bake (bake/building_size.py,
  facts row building.size), the far law (structure follows tree), the models' measured doors, storeys, form and folk. Each first
  visible change goes to the user's look: two-storey houses at their door's size, far at the trees' 0.35, the house beside you
  shrinking on zoom-out, the hobbit door at Fable's 2.3 (the row's `proposed`), the Treehouse.

## Sources
FEAT.271; the coordinator's notes, 2026-12-02; criteria-DRAFT.md, icon-census.md and fable-size-design.md (storage, houses-sides-1202).
