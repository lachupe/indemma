# 0479 — A huge hall or cavern gets bigger rooms; a scaled play zone only where rooms cannot grow, with the user's say
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-11-24 and 2026-11-28)   Decided by: the user
Tags: scale, caves, blue-mountains, layout   Tickets: FEAT.268, FEAT.285
Replaces: 0089, 0157

## Evidence
- 2026-11-24: "props in the room will increase in size. This becomes overly complicated".
- 2026-11-28: "we should always try to solve size with well size. Scale is last resort."

## Decision
1. A hall, cavern or any room whose words make it huge is made big by its rooms: a hand `size`, its level re-placed, a cavern grown into free cells (`tools/cavern_space.py`, then `tools/place_by_hand.py`). (from 0089, 0157)
2. A scaled play zone is used only where the rooms cannot grow, and only with the user's say for that place. (from 0157)
3. Where it is used, props at the room's scale are decided in the bake, and wall props are scaled and kept on their walls. (from 0089)

## Why
Scaled figures in a hall "look strange", and play scale changes the size of props in a room and its neighbours. (0157, 0089)

## Consequences
Gabil Felak grows by size, not by a play zone. Durin's Bridge keeps its play zone (a narrow deck, not a hall). (0157)

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0089 | 1, 3 | "The play scale is the fallback": 0157 makes it a last resort. |
| 0157 | 1, 2, Consequences | Removing `PZ.gabil-felak`: done. |
