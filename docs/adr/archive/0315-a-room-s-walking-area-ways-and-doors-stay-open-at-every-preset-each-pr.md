# 0315 — A room's walking area, ways and doors stay open at every preset; each preset shows a prefix of one ranked list
Status: superseded by 0503
Date: 2026-12-10   Decided by: the user
Tags: dial, land-cover, perf, trees   Tickets: PERF.36, FEAT.303

## The user's words
On the PERF.36 design (2026-12-10), asked whether Balanced and Full may show extra trees in other spots than today:
> "yes, what matters is final look, not exact spots. Possibly leaving the player area open is one requirement"

On the census's question whether low plants count as the area kept open (recommendation: grass and flowers up to 0.3 high
stay off the ways and doors at every preset, low grass may stay on the open walking area):
> "2 yea"

On how the extra trees are laid:
> "Why not in bake? Once and for everyone?" "So how will it work? How many levels for trees count?"

## Context
The census (PERF.36 session 0, `<storage>/perf/tiles-1210/CENSUS.md` section 7) found the area open for most pieces but not
for all. A dark wood's trunks at the room's edge and a lone or named canopy tree skipped the area test
(`TerrainDressing.stand_tall(edge = true)`, `CanopyWood.stand_named`): 469 own trunks on ways. An extra rank starting at
t 0.3 or later (`area_start`) was tested against the area's core (radius 2) only: about 12,000 extra trees on the area ring
or the ways at the richest preset. Low pieces stood on ways at the 35 % share the area allows them.

## Decision
1. **The player area is one rule, owned by `ActiveArea.allows()`** (facts row `dressing.player_area`). The area is the
   room's walking area (the circle round the stand point, the floor indoors, or the play zone) and a way from the stand to
   each exit, the door at its end included.
   - Nothing taller than `ActiveArea.LOW` (0.3) stands on the area or a way: no tree (its crown's half off the area, its
     trunk off the ways), extra, rock or stone, at any Graphics preset and any rank.
   - Grass, flowers and stones up to 0.3 high never stand on a way or a door; on the walking area a thinned share stays
     (`ActiveArea.low_kept()`, ADR 0068: the area is not bald).
   - Every placement path goes through it: own pieces, a dark wood's and a canopy wood's trees, the named tree, extra ranks
     of every start. There is no far-rank exception (`area_start` is gone) and no edge bypass.
2. **Density holds.** A dropped piece is replaced, not lost: an extra rank's dart is drawn off the area and its ways, a canopy
   wood counts only the trees that stood and goes on to its next spot, the named tree takes its next place.
3. **The prefix rule.** Each room's dressing is placed once, for the richest preset, in rank order; a preset shows the first N
   of each class (its `dial.budget` cap) and the zoom a prefix of that. Every preset is a part of the same list ("once and for
   everyone"); the exact spots may differ from earlier pictures, the final look is what is judged.

## Why
The user's: the final look matters, not exact spots, and the player's area stays open. Because every preset is a prefix of
one list, a rule that holds for the list holds for every preset; the rule is checked once, where the list is made.

## Consequences
- Refines ADR 0068 (what stays on the area) and FEAT.303 (the far-rank exception is withdrawn).
- From afar a wood no longer closes over the room's own path; the trees that would have stood there stand beside it.
- Judged by `tests/active_area_smoke.gd` (no own or extra piece taller than 0.3 on the area, none at all on a way) and
  `tests/distance_dial_smoke.gd` (every extra rank passes the area test).
- The prefix rule is applied where the ranked list is stored (PERF.36's dressing rows, `room.dressing_rows`); until then the
  runtime's own extra ranks follow decision 1 and 2.

## Sources
PERF.36; `<storage>/perf/tiles-1210/DESIGN.md` sections 3 and 8; `<storage>/perf/tiles-1210/CENSUS.md` section 7.
