---
id: "FEAT.155"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/exits"
legacy_id: "FEAT.155"
owner: "unassigned"
user_word: {"quote": "This looks good, very good", "day": "2026-12-24", "source": "chat with House kit, after looking at #goto 3185, 3188, 3192 (Old Forest) and 3239 (hills room) in the game", "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
closed: "2026-12-24"
---

# FEAT.155 — Exits package 3: no closed side over a through-way, no border where none is named (FEAT.141)
## Goal and scope

Package 3 of FEAT.141 (exits and openings; `indemma-knowledge/proposals/exits-openings-2026-10-28/CONCEPT.md` §1.3 rules
R1 and R2, §4.6 contract T7, §6 row 3). Related: FEAT.67 (room borders), FEAT.51 (join pass for exits whose rooms do not
touch), FEAT.142 (EdgeWay owner, package 1), FIX.314 (a closed side must read closed).

R1: no border unless a room names one. R2: a ROAD, water, RANDOM or through-way exit is never closed. T7: no way between
rooms of open ground is closed on both faces with no opening.

What the census found (`tools/through_ways_census.gd`, one line per side a way crosses, 81,311 sides on adra-2026-09-20).
Grouped by cause, sides with a way whose boundary stands a border without a door, mouth or named opening:

| Cause | Sides (open ground) | In this package |
|---|---:|---|
| The edge of an instance's space: the way leads to a room not across it in the space's frame, and `boundary()` closed the side as a side with no way out, gap in the middle (`edge_of_space()` then `closed_kind()`). A hedge with a gap over a forest path, rock over hills, the Old Forest's maze, Rivendell, Emyn-nu-Fuin | 270 (16 RANDOM) | **yes** |
| The same, in a miniature (`MapLayout.realised()`) | 58 | no: the user's own ask, 2026-09-26, "At least the rooms in the miniature itself should render a clean wall" |
| A Portal's model stands inside the room against the side (`inner_footprint()`, `side_door()`): the side keeps its border toward the room beyond, the model is the way in | 310 | no: package 8 (fronts and mouths) |
| A stray way in a town (`stray_way()`, FIX.54): the target is not across, a built room is | 26 (2 RANDOM) | no: a wall between two rooms with no way between them; FEAT.51 |
| One-way into water (`water_one_way()`, MAPEDIT.112-113): the water's face stays its bank | 34 | no: R7, one-way drawn one-way |
| A building's wall at a doorless way (`MapBuildings.doorless_wall()`), field to house | 188 | no: a built front, package 8 |

## Acceptance

- One owner: `MapPresentation.boundary()` asks `open_space_edge()` before it closes a space's edge; EdgeWay (FEAT.142)
  reads `boundary()`, so its closures follow with no change of its own.
- A way out of an instance's room of open natural ground (field, forest, brush, road, hills, mountains, water; not walled
  in, not a town's or a building's, not underwater, not a miniature's) at its space's edge is open floor, as a world room's
  way to nobody is. A hand's `boundaries` or the words' named wall (`named_wall()`) still close it.
- Sides with no way out keep their border (FEAT.67), so FIX.314's report ("there is no exit south") is not touched: only
  sides with a way change.
- Contract test `tests/through_ways_smoke.gd` (fast, synthetic map): R1/R2 on an instance's field (a RANDOM way too), the
  town's wall kept, a closed side kept, the EdgeWay face, T7 over every edge, the miniature's clean wall kept.

## Validation

`tools/quick_gate.sh through_ways_smoke edge_ways_smoke borders_smoke`; census before/after on the shipped map
(`tools/through_ways_census.gd`, in sibling `storage/exits-pkg3/`).

## Decisions and evidence

Decided here (small ambiguities, the brief's leave):

- R1 is read as "at an exit": no border where a way crosses unless named. Closed sides with no way keep FEAT.67's border
  (FIX.314's intent: a missing exit stays readable). R1 does not remove the default hedge or rock of closed sides.
- Miniatures keep their clean wall with the gap (the user's 2026-09-26 words win over R2 there), RANDOM included: the 6
  RANDOM sides of the maze miniature 119891-119955 keep their hedge gap. Unsure; the user's look may say otherwise.
- An instance's open room at its edge stands on InstanceSurround's open ground from the anchor's land
  (docs/current/world-streaming.md, "The instance surround"), so its floor does not end in a bare edge, which was the
  reason for the clean wall in the first place.
- Underwater rooms keep the rock (open floor under water at a space's edge reads as nothing).
- Stray RANDOM ways in towns (17327 north, 99544 west) are left closed: opening them cuts a gap in the wall of a building
  that has no way back. FEAT.51's join pass is the place for them.
- The Portal-side class (310 sides, "side hedge, closed; portal window house") is the largest closed-side group of the
  study's 415 rows; it is package 8's (the front wall with one opening), not this package's.

Evidence: `storage/exits-pkg3/` beside the checkouts: `before.tsv`, `after.tsv` (the census), `changed_sides.tsv` (245
sides) and `changed_rooms.tsv` (194 rooms). By space: the Old Forest 149 sides, Emyn-nu-Fuin 14, Rivendell 11,
Ost-in-Edhil 8, the rest 1-4 each. By kind: hedge to none 153 (forest 81, field 35, road 20, brush 17), rock to none 92
(hills 56, mountains 19, water/shallow/rapids 17).

## Handoff / resume

Updated: 2026-10-29 CET
Commit: branch `feat/exits-pkg3` (not landed)
Implemented: `MapPresentation.open_space_edge()` and its use in `boundary()`; `tests/through_ways_smoke.gd`;
`tools/through_ways_census.gd`.
Validation: `tools/quick_gate.sh through_ways_smoke edge_ways_smoke borders_smoke` PASSED (6 of 6 with architecture, overlay sources, scripts compile; 95 s) on 555876b07, which differs from the branch head only by this line. through_ways_smoke fails on the old code (checked by switching open_space_edge() off). Not run: the map tier (ground_edges_smoke, town_sides_smoke, big_places_smoke): the verifier's.
Next action: the user's look at the Old Forest (3185, 3188, 3192), Rivendell and one hills room (3239) from inside the
instance; then landing.
Blockers / unverified: no capture (none asked); the land under an opened side at an instance's edge (InstanceSurround) not
seen; the bake's `borders` letters for these sides not re-read (the bake opens exit sides already).
Proposed TODO / changelog text: "FEAT.155 (exits package 3): an instance's room of open ground keeps its ways out at its
space's edge open, no hedge or rock nobody named round them (245 sides, 194 rooms: the Old Forest, Rivendell, Emyn-nu-Fuin)."

## Question for the user

- On main since the history import: an instance's open-ground room keeps its ways out at the space's edge open, with no hedge or rock nobody named round them. Is it right in the Old Forest (3185, 3188, 3192) and the hills room 3239?

## Audit 2026-12-20

Moved from `needs-verification` to `needs-decision`: `blocked_on: user` with open question under `## Question for the user`.

## 2026-12-21 confirmation

The user requested that tickets waiting for confirmation be tracked as awaiting verification. No design decision remains. The Old Forest and hill check above still needs a verdict. No acceptance inferred.

## 2026-12-23 not seen yet

The user, asked whether the open edge exits look right (3185, 3188, 3192, 3239): "I haven't seen it yes, or haven't realized it". No verdict, stays open. To look in the game: #goto 3185, #goto 3188, #goto 3192, #goto 3239.

## Closed by the user, 2026-12-24

> This looks good, very good

Source: chat with House kit, after looking at #goto 3185, 3188, 3192 (Old Forest) and 3239 (hills room) in the game. Recorded by 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a.
