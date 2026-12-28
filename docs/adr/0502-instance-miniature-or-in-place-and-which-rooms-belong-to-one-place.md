# 0502 — Instance, miniature or in place, and which rooms belong to one place
Status: accepted, revised in part by 0583

[0583](0583-moria-starts-with-monumental-junctions-and-uses-inner-instances-select.md) allows a hand to split a place inside Moria only, revising point 5 below.
Date: 2026-12-21; decisions of 2026-09-26 to 2026-12-16   Decided by: the user (0044, 0138 and 0406 via the coordinator)
Tags: instances, miniatures, layout, cities, spaces, map-edits   Tickets: FEAT.76, FEAT.224, FIX.380, FIX.660

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- 2026-12-16: "miniatures do not work well if they are too small (fornost, possibly hobbiton), if they have exits down ... But sometimes
  they DO workd rather well. I do not like writing a general rule right now and changing 200+ places I possibly haven't thought about."
- 2026-12-16: "Once instance shall stay one instance, it is easier to navigate this way."
- 2026-10-04: "it got to be all ALL ROOMS IN THE CITY part of the city".

## Decision
**Which form**
1. A hand's display, footprint or scale wins. (from 0406)
2. Prefer an Instance. A Miniature only where two or three rooms must fit one cell, an estimate that a hand overrides where it looks wrong.
   Small places whose rooms fit at full size are drawn in place. (from 0023)
3. A space squeezed below full fit that is entered up or down, or laid over more than one storey, is an instance, never a miniature. (from
   0406)
4. Every underground place is an instance by default, with only its mouth or hatch in the world. (from 0044) This does not reach spaces at
   full fit (scale 1), down caves and houses under their front room included: they stay until the user decides them place by place. (from
   0406)
5. An instance is never split. A space inside one stays drawn inside it whatever its storeys; storey rendering is the fix there. (from 0406)
- With no hand display `LayoutPlacement.auto_display()` decides, one rule for both layouts (fact row `space.auto_display`). (from 0406)
- Visible miniature doors are walked through. A side-entered miniature is walked in the parent world. (from 0023)
- One-way exits stay as they are, with no new look or piece. (from 0044)
- A miniature named for one tree: ADR 0440.

**One village** (from 0110)
- Its streets, mill, inns and post office are one space with at most one nested space where packing needs it (Hobbiton's small street). They
  are not scattered into several instances or models inside rooms.
- It gets enough ground, taking in a road's rooms or a few more, rather than squeezing into one or two cells. Hand layout is expected. Ways
  stay neighbours where the map allows, and bent ones are named.

**One city** (from 0109)
- Every room of a city (its zone, its streets' neighbours, its upper storeys and cellars) is drawn inside its footprint: cell to cell with
  its streets, stacked over or under its room when reached up or down, squeezed into a cell when it does not fit.
- A rule or layout that turns a block of the city into a separate place, or leaves a city room in open land, is a bug fixed in both the data
  and the rule. One reported case means a sweep of the whole town, with the other towns' counts reported.

**Rooms added later** (from 0138)
- A room a new map adds inside an instance, miniature or legend home (reached only through it, or hung on its rooms) joins that space. The
  new-map checklist checks it.
- A hand space binds by its rooms, not by a generated space name.
- Rivendell: 123229-123231 belong to the hand miniature `space:private-stair`. `space:emmanuelle-s-boudoir` is rejected.

## Why
Miniatures read badly when small and cost hand work, and those with exits down overlap; one instance is easier to navigate than nested ones.

## Consequences
- A free-standing building's separate inside (ADR 0085) still stands in the city; how the two meet for city houses is open. (from 0109)
- Miniatures that are too small stay open. (from 0406)

## Replaces
- 0023: carried whole.
- 0044: carried. Dropped: "every underground place is an Instance" for spaces at full fit (replaced by 0406).
- 0109, 0138: carried whole; examples dropped.
- 0110: carried. Dropped: the user's 2026-09-26 wish that Hobbiton be a miniature, which 0110 leaves to 0023 and 0044.
- 0406: carried. Dropped: counts of 2026-12-16.

## Sources
The tickets above; docs/contracts/facts.json; tools/place_by_hand/rivendell_picture_rooms.json.
