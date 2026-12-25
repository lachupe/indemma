---
id: "FEAT.160"
kind: "feature"
status: "done"
priority: "P2"
area: "bodies/walker"
legacy_id: "FEAT.160"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.160 — Walker moves for one-way edges: slide, drop and land, swept by a current, fall through a chute

## Goal and scope

Type: task. Depends on: FEAT.158 (the one-way kind). Can be built on a synthetic map before FEAT.159's land lands.

Today the body walks the drawn ground (`src/runtime/app/walker.gd` `walk_path()`, `place_on_ground()`), and only a CLIMB plays a
clip (`RoomWaysBuilder.climb()`, `src/runtime/rooms/room_ways_builder.gd:651`, played backwards going down). A one-way's
"why" should also show in the move (one-ways study `indemma-knowledge/proposals/oneways-2026-10-29/README.md` §3.1-3.4):

- **slide**: a crouched or leaning pose carried down the slope faster than a walk, standing up in B;
- **drop**: a hop off the lip, a fall, and `jump_land` (the clip exists, `src/runtime/bodies/entity_view.gd:182`) in B;
- **swept**: the swim clip faster, the body carried down the step and turning a little;
- **chute**: a fall through the floor, landing with `jump_land` on the heap in B;
- **portal**: fade out and in (`src/runtime/bodies/body_fade.gd`).

The move is picked from the edge's `one_way_kind`, and only for the direction A to B. Mounted figures are left as
`climb()` leaves them.

## Acceptance

- On a synthetic map, each kind's step plays its move and ends at B's spot, facing on.
- A two-way edge and a maze's one-way play the walk as today.

## Validation

A walker smoke on a synthetic map; `tools/quick_gate.sh <that smoke>`. The user's look at one of each, when asked.

## Decisions and evidence

- Study: `indemma-knowledge/proposals/oneways-2026-10-29/README.md` §3 (Walker lines), §4 item 3, §5 step 4.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: docs/oneways-study (this record)
Implemented: nothing
Validation: none
Next action: the slide and the drop on a synthetic map
Blockers / unverified: the pack has no slide clip; a schematic pose first
Proposed TODO / changelog text: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
