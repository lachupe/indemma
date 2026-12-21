# 0157 — A great hall gets its size from bigger rooms; scaled figures only as a last resort
Status: superseded by 0479
Date: 2026-11-28   Decided by: the user
Tags: scale, blue-mountains, caves, layout   Tickets: FEAT.268, FEAT.285

## The user's words
> I played a bit and saw scaled halls in blue mountains - i did not like them much. it looks strange. So we should always try to solve size with well size. Scale is last resort.

## Context
The scaled play zone of FEAT.268 landed with Gabil Felak, the great cavern of the Blue Mountains halls, as its first room
data (`PZ.gabil-felak` in `data/overlays/play_zones_hand.json`, figures at 0.4). The user saw it in the game.

## Decision
A hall, cavern or any room whose words make it huge is made big by its rooms: a hand `size`, its level re-placed, a cavern grown
into free cells (`tools/cavern_space.py`, then `tools/place_by_hand.py`). A scaled play zone is used only where the rooms cannot
grow, and only with the user's say for that place.

## Why
Scaled figures in a hall "look strange".

## Consequences
Refines 0089 (bigger rooms first, play scale the fallback): the fallback becomes a last resort. `PZ.gabil-felak` is removed;
Gabil Felak is to be grown by size on the Blue Mountains layout work (FEAT.285). Durin's Bridge keeps its play zone (a narrow
deck, not a hall).

## Sources
FEAT.268, FEAT.285; ADR 0089; the user to the Blue Mountains session, 2026-11-28.
