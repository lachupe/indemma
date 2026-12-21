# 0109 — Every room of a city is drawn inside the city, never across water or alone in a field
Status: superseded by 0502
Date: 2026-10-04   Decided by: the user
Tags: cities, layout, instances

## The user's words
> 1633 and its easter rooms cannot be separate instances. They got to be part of the city
> Dammit and 1709, it got to be all ALL ROOMS IN THE CITY part of the city, just up there, nbot in some field as a single room!

## Context
At the Grey Havens a block (1633 and its eastern rooms) was drawn as a separate instance across water, and 1709 stood alone
in a field.

## Decision
- Every room that belongs to a city (its zone, its streets' neighbours, its upper storeys and cellars) is drawn inside the
  city's footprint: cell to cell with its streets, stacked over or under its room when reached by a way up or down, squeezed
  into a cell when it does not fit.
- A rule that turns a block of the city into a separate place away from the town, or a layout that leaves a city room in open
  land, is a bug fixed both ways (the data and the rule).
- When one case is reported, sweep the whole town for the same pattern and report the other towns' counts.

## Why
Not recorded beyond the quote.

## Consequences
A free-standing building's separate inside ([0085](../0085-free-standing-building-model-plus-inside.md)) still stands in the
city; how the two meet for city houses is open.

## Sources
The coordinator's notes, 2026-10-04.
