# 0003 — Nature has no straight lines; the land itself is the cliff
Status: accepted
Date: 2026-10-02   Decided by: the user
Tags: art, land, sides

## The user's words
> Let it be a cliff, nice looking one, with natural sides and natural rock and no straight lines. We should eliminate straight lines in the nature.

## Context
The mountain block's cliffs read from afar as rows of rectangular walls. Rooms stand on a square grid, and anything
drawn on a cell's line (a plumb face, a level top, a ruled floor edge) reads as a box however good the rock looks.

## Decision
- No natural feature (cliff, bank, scarp, shore, ground edge, woods, hedge outline) follows a cell line or stays level
  over a row: check the plan-view line, the silhouette, the ends and the corners.
- Where two rooms stand far apart in height, the land itself carries the cliff, rather than planes on cell lines.
- Built things (walls, houses, kerbs) may be straight. Ground transitions wander; roads still meet their exits.

## Why
A grid-aligned natural edge reads as a box, whatever its texture.

## Consequences
Every land, side and cover stage is judged on its outline as well as its texture. Fields keep straight borders
because they are built ([0067](archive/0067-ground-blends-radially.md)).

## Sources
The coordinator's notes, 2026-10-02; docs/decisions/current-project-decisions.md "Readability, discovery and figures".
