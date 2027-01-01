# 0621 — Two map rooms may stand under one roof outside a town and three or more go to the user first
Status: accepted
Date: 2027-01-01   Decided by: the user (via the coordinator)
Tags: rooms, roofs, houses, instances   Tickets: FEAT.944

## Evidence
> We fix this with scaling. Khuzur experience showed, that this is required some times when standing still. So 2 rooms gets my ok. 3 room
> houses should be checked

> 3 map rooms that is

Both of 2027-01-01. They follow what the user had said on 2026-12-22:

> in a city this makes more sense then outside. Outside a house coverind 2-3 rooms will look too big

## Context
A hand could join rooms under one roof only in a town. The Laughing Elf (1592, 1593) is one inn of two rooms in a village. Drawn over its
two cells it is 16 by 32 m, too big for the village.

## Decision
- A hand row may join two map rooms of one place under one roof, in a town or outside one.
- Outside a town the pair may be drawn smaller, both rooms at one scale. That answers a house that looks too big: its inside keeps its size
  for the people in it, who are drawn at the same scale.
- A house of three map rooms or more is shown to the user first. Outside a town the step refuses such a row. In a town a new one waits for
  the user's word; the one that stands keeps its own.
- Nothing joins by itself. Each house still needs a row with its rooms, its source and its reason. The pair covers at most two cells and
  fills one rectangle on one floor.

## Why
The user's objection to houses over several rooms outside a city was their size, and scaling takes it away.

## Consequences
- Revises 0501 in part: a hand joins rooms under one roof by a row of two rooms outside a town too, not only by the place's `one_roof`. Its
  rule that touching rooms of an instance are separate buildings until a hand says otherwise stands.
- `plot_house.rooms_of_join` holds the rule for plot houses, elven roofs and whole houses.
- The Laughing Elf is the first such pair. Other pairs the rule now allows change only when a hand writes their row.

## Sources
FEAT.944; the user's words of 2026-12-22 in `joined.why` of `data/house_kit/plot_houses.json`.
