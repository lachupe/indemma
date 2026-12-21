# 0503 — What may grow or stand on a room's walking area, ways and doors
Status: accepted
Date: 2026-12-21; decisions of 2026-11-16 to 2026-12-20   Decided by: the user
Tags: dial, land-cover, perf, trees   Tickets: PERF.36, FEAT.303, FIX.1119, FEAT.700

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- PERF.36: "what matters is final look, not exact spots. Possibly leaving the player area open is one requirement".
- FIX.1119, the square grass at Far Downs (2043): "I'd like it to change"; at acceptance "obviously still in blocks".
- FEAT.700, standing wheat across walking areas and exits: "Up to the knee is ok."

## Context
Keeping every plant off the ways left bare lanes through each cell, so open country showed a grid.

## Decision
The player area is the room's walking area (the circle round the stand point, the floor indoors, or the play zone) plus a way from the
stand to each exit, with the door at its end. `ActiveArea` is the one owner (`allows()`, and `grows()` for the land's grass; fact row
`dressing.player_area`); every placement path
asks it, with no exception for distant ranks or edges. (from 0315)

| What | Walking area | Ways | Door of a walled room |
|---|---|---|---|
| Trees, rocks, stones, any piece over 0.3 (`ActiveArea.LOW`) | none | none | none |
| Low pieces up to 0.3: flowers, small stones, tufts | thinned (`low_kept()`) | thinned | none |
| The land's own grass (CoverPlan near grass, `fine_grass`, `fine_tall`) | as on open land | as on open land | none |
| Standing grain, outdoors | up to knee height | up to knee height | none |

(row 1 from 0315; row 2 from 0068, 0315 and 0339; row 3 from 0431; row 4 from 0447)

- The table holds at every Graphics preset and every rank: own pieces, dark and canopy woods, the named tree, extra ranks. A tree keeps half
  its crown off the area and its trunk off the ways. (from 0315)
- The area is not bald: road, bones, small props and low ground detail stay on it, thinned. Models and tall pieces stay out. (from 0068)
- An open room's exit is open land, not a door. (from 0339)
- Grain keeps its usual height elsewhere. The cap includes the ears. Real roads, walled doors and plot margins stay clear. Harvested fields
  and every other cover keep their own rules. The cap of 0.45 units, a quarter of the figure, is an implementation choice. (from 0447)
- A dropped piece is replaced, not lost: an extra rank's spot is drawn off the area, a canopy wood goes on until its count stands, the named
  tree takes its next place. (from 0315)
- Each room's dressing is placed once, for the richest preset, in rank order. A preset shows the first N of each class (`dial.budget`) and
  the zoom a prefix of that. Exact spots may differ from earlier pictures; the final look is judged. (from 0315)

## Why
The player's area stays free of anything tall, and grass is ground that is walked through. (from 0315, 0431) Empty crosses broke the
planted rows of the Shire fields. (from 0447)

## Consequences
- From afar a wood does not close over the room's own path. (from 0315)
- A field must remain walkable and its planting must survive a reload. (from 0447)
- Checked by `tests/active_area_smoke.gd`, `tests/distance_dial_smoke.gd` and `tests/cover_plan_smoke.gd`.
- Open: heath, marsh blades, weeds and crops other than standing grain still follow row 2, so a wide heath may show lanes; file a ticket if
  seen. (from 0431)
- Until PERF.36 stores the ranked list, the runtime's own extra ranks follow the table and the replacement rule. (from 0315)

## Replaces
- 0068: carried whole.
- 0315: decisions 1 to 3 carried. Dropped: "never stand on a way or a door" for low pieces (replaced by 0339, 0431, 0447); census counts.
- 0339: ways and doors carried. Dropped: its limit on the land's grass (replaced by 0431).
- 0431: carried whole. Dropped: its other-piece clause for standing grain (replaced by 0447).
- 0447: carried whole.

## Sources
PERF.36, FEAT.303, FIX.1119, FEAT.700; src/shared/rooms/active_area.gd, src/runtime/world/cover_plan.gd. Field borders: ADR 0067.
