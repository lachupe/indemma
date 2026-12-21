# 0492 — A fall death trap is an undrawn cleft with a skull post; other death traps draw as their words say
Status: accepted
Date: 2026-12-21; decisions of 2026-11-22 and 2026-11-25   Decided by: the user (0142 via the coordinator)
Tags: deathtraps, caves, rooms, land   Tickets: FEAT.212

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "Death trap should be just hard override - drop into cavern or so. No city texture or road. No red hughlught."
- "Well, not all death traps are drops, but this one for sure is"
- "keep the skull post! forever! ;)"

## Context
Death-trap rooms were drawn as red-outlined brick floors, like a broken city tile in the land.

## Decision
- No death-trap room gets a red plate, a city texture or a road. One rule, not per room. (from 0081)
- The skull post stays on death traps. (from 0081)
- A room that is a death trap and a fall (`DEATHTRAP` with `is_fall`) is a hard override: it is not drawn as a room. The land shows the
  cleft dropping away, dark (from 0081), and a skull post stands at its lip. (from 0142, refining 0081's cavern or pit)
- Any other death trap is drawn as its words say. (from 0081)
- A fall that is not a death trap, however high its damage (Ost-in-Edhil), stays a real, drawn place. (from 0142)

## Why
Nobody can stand in such a room, so there is nothing to draw. (from 0142) The brick plate looked like a broken tile. (from 0081)

## Consequences
Death-trap drops are deep (ADR 0499). A test covers the rule with Ost-in-Edhil as the counter case, and the list of falls that are no
death traps goes to the user. (from 0142)

## Replaces
- 0081: carried. Dropped: drawing the fall's own cavern or pit as a room (refined by 0142); the count of about 32 rooms.
- 0142: carried whole.

## Sources
The coordinator's notes, 2026-11-22 and 2026-11-25; bake/water/falls.py.
