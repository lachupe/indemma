# 0129 — Special places get models by combined prominence; HIDDEN outside doors stay hidden in the model
Status: accepted, revised in part by 0504
Date: 2026-11-22   Decided by: the user
Tags: special-places, models, doors

## The user's words
> Keep them hidden

(of outside doors flagged HIDDEN on the map.)

## Context
The village-models and hidden-doors questions; the Dark Chapel model was praised as eye candy worth doing well.

## Decision
- Special places (gems) are chosen for a generated model by prominence that combines markers: landmark fame and lore, being
  the highlight of its area, size in rooms, prominent mobs inside, the user's own words. No single marker decides (the Carrock
  has 2-3 rooms and no mobs yet is a must-have; a 5-room village can matter less than a one-room place).
- Generate the most obviously prominent first; reuse generic models (by exit pattern) for the rest.
- Study only the places about to be generated.
- Outside doors flagged HIDDEN stay hidden in the model, even when the words show them.

## Why
Not recorded beyond the quote.

## Consequences
Secret doors: [0039](archive/0039-secret-doors-stay-concealed.md). Spending and place studies: [0026](archive/0026-model-spend-needs-users-yes.md).

## Sources
The coordinator's notes, 2026-11-22.
