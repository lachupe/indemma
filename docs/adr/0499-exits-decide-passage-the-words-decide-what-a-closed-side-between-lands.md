# 0499 — Exits decide passage; the words decide what a closed side between lands looks like
Status: accepted
Date: 2026-12-21; decisions of 2026-10-04 to 2026-11-22   Decided by: the user (the 2026-11-22 wall lines by the coordinator on the user's "up to you")
Tags: sides, land, hills, canyons, mountains, exits, readings   Tickets: FEAT.67, FEAT.226, FEAT.227, FIX.69, FIX.475

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "So the reading should only help form proper view." (2026-11-12)
- "Hills should be placed where we believe hills are. Impassable thorns turning into rock should just like never happen." (2026-11-13)
- "crevices and abrupt drops without smoothing, we really need this" (2026-11-12)

## Context
Smeared heights read as walkable where the map is closed, rock stood where the words name thorns, and rows of boulders read as filler.

## Decision
**Passage**
- Only MUME's exits decide where one can go. A reading never makes a walked side impassable or a closed one walkable. The edge kind (walk,
  smooth, face, open) comes from the exits; the look comes from the pair of land families and the words (slope path, steep bank, rock step,
  cave mouth, rock wall, building side, canyon wall, bank). (from 0052)
- An exit is never drawn as an impassable wall. Where the two rooms' words differ, the outside room's words decide. (from 0052)
- An exit is walkable: a gentle slope or steps, as the words describe the climb. (from 0053)

**A closed side**
- A blocker the words name (wall, thorns, thicket, hedge, fence, ditch, water) comes first: it wins over the land and draws as itself. (from
  0061)
- Between different lands by the words (hill against plain, ridge against valley) it is an abrupt face at that side: cliff, bank, scarp or
  drop, high enough to read impassable on its own, even on a small hill. (from 0053) A hill or rock face goes only where the words or the
  area say hill, slope or cliff. (from 0061)
- When closing a side or laying out a hilly or mountain place, first look for a height step, one branch a level lower with a cliff drop
  between, before a boulder wall. The step is land or hand elevation, never a storey (ADR 0018). The rock masses of FEAT.91 stay. (from
  0102)
- The same hill on both sides: same level, and the side follows the words (both say hedge: a hedgerow). (from 0053)
- Otherwise the bake shapes it as varied natural land, not a row of small boulders. Where a rock or bush line is the side, it is one
  continuous course chosen by the room's words (a hedge or thicket band for bush, a low rubble bank for rock), with no gaps at eye level and
  not taller, denser boulders. (from 0035)
- Rooms whose land reads as a hill while their closed sides name walls or thorns are flagged as likely misreads. (from 0061)

**Shape**
- Inside one body of connected rooms the land stays smooth. (from 0053)
- Precedence: room words, then area logic, then terrain maps. Added-up rise steps (+1.5, ++4) only say roughly where land is higher and
  never decide edges. (from 0053)
- Crevices, gorges, abrupt drops, rims and crests stay sharp, outside the smoothing. Mountain ridges are sharp, with break lines and vantage
  points. One shared abrupt-face piece serves hill faces, canyon walls and ridges. Caradhras reads as one dominant peak. (from 0054)
- Death-trap drops are deep. Canyons need not be deep otherwise. (from 0053) A walked path across a canyon: ADR 0451.

**Special sides** (from 0130)
- A special treatment of a room's side (open water, a cliff over the sea, a gap) comes from an explicit, extendable hand list in one data
  file: room, sides, treatment. Every other room keeps its normal walls.
- A rule for them is proposed only where the user asked for one. When a rule gives cases the user calls wrong, fall back to the list rather
  than tune the rule.
- At the Gulf of Lhun the user's list is 104383-104392, 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563. Rooms like 108298,
  1368 and 1367 have a wall to the west.

## Why
A closed side must read as "cannot go there", and the room's words describe looks, not walls.

## Consequences
- Hills work is accepted when every closed side between different land reads as a barrier and every exit as a way through. (from 0053)
- See also ADR 0003 (no straight lines in nature), 0041 (the bake draws every side), 0311 (how a closer fades), 0443 (summits).

## Replaces
- 0035, 0052, 0053, 0054, 0061, 0102, 0130: every decision carried. Dropped: room examples and the history of each complaint.

## Sources
The tickets above; the coordinator's notes of the dates above; fact rows `side.border`, `side.letter`, `side.closure_by`, `land.hill_face`.
