# 0557 — On a bridge people stand on the whole deck, and an empty heap takes no floor

Status: accepted
Date: 2026-12-25   Decided by: the user
Tags: combat, crowd, bridges   Tickets: FEAT.756

## Evidence

2026-12-25, on the recommendation "Loot: the crowd only avoids the pile when something lies there. Shopkeepers keep today's rule."
and "Bridges: the whole deck counts as playable." Answer: "Looks better, implement like that, we will test".

## Context

In a fight of 13 against 13 on the Brandywine Bridge both sides packed on half of the deck. The crowd was given the outdoor
circle of radius 4 there, and every room kept the places of the heap and the herbs free with nothing lying in them.

## Decision

- On a bridge without a measured zone a figure may stand anywhere on the deck (`FigureFloor.on_floor()`), in and out of a fight.
  A measured zone, and the level part an arched bridge model states for itself, stay the limit where there is one.
- The crowd keeps off the heap and the herbs only while something lies there (`GroundItemsView.lying()`). A keeper keeps off
  their places always, so that he does not move when something is dropped (FIX.347).
- Where a battle line does not fit, everybody gets smaller before the line is given up (decided by session Combat, from the
  user's word of 2026-12-24 that the 75% limit makes no sense).

## Why

Room between the figures is what lets the player tell the sides and the tanks apart.

## Consequences

- When something drops, whoever stands in its way walks off it; others of the same kind may move with him to keep MUME's order.
- The bake's dressing still reads `ActiveArea`; no baked data changes.
