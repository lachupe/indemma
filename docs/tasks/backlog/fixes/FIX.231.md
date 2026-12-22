---
id: "FIX.231"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FIX.231"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.231 — Openings down in open country stand out of the land (Shady Place 8475): set them into the drawn ground

## Goal and scope

The user, 2026-10-16, with a picture at Shady Place 8475 (its hidden way down, the door "slab", to the Hidden Cave 9214):
"this exit down is standing out, literally. and quite a lot", and that ways down and props should always be placed
knowing how high the ground is. The way down was drawn as a hatch frame on a dark box standing 1.9 over the snow.

Cause: a way up or down is built at its anchor's height (`RoomLayout.point()`, 0 unless the anchor stores a third
value), in the room's ground frame, whatever the drawn land does there. On a shaped outdoor floor the land under the way
can lie metres above or below that height, and an opening's lining (`Mesher.lining()`, from the floor down) then stands
out as a box. R.3 P1 put props and the crowd on the drawn ground, and `head_model()` (a ruin over a way) reads it, but
the built ways never did. The found layer (R.4) stores seats for spaces only, so open-country rooms weren't covered.

Scope (client code only, no map data, no bake, no found pass, agreed with the coordinator session 2026-10-16): the
openings in the floor, i.e. ways down of kind hole, trapdoor, ladder, rope, rope_ladder, stairs, winding
(`RoomWaysBuilder.sunk()`; not on a side, ledge, slope or arrow alone, no hand height). Climbs, trees, slopes and ways up
are FIX.232.

## Acceptance

- No opening in the floor in open country stands more than 0.3 over the lowest drawn ground over its opening.
- Where the land rises across the opening, its cut side is lined up to the ground (no open gap under the floor).
- The hatch's lid, the way's arrow and its pieces move together.

## Validation

`tests/ways_on_ground_smoke.gd` (new): the census map-wide (adra.xml, shipped layers) plus the built way at 8475.
Gate: `tools/quick_gate.sh ways_on_ground_smoke door_ways_down_smoke stairs_smoke vertical_ways_smoke way_kit_smoke
way_placement_smoke`.

## Decisions and evidence

- Census before (origin/main 4417a09b4, 2026-10-16; storage/fix231/census-before.json): 995 ways in open country;
  210 proud (hole 53, stairs 22, trapdoor 14, ladder 6, winding 3, rope_ladder 1, the rest climbs, trees and slopes),
  143 buried. Worst: 8099 Circle of Stones, hole down, 10.97 proud. Built at 8475: the pieces' top 2.19 over the lowest
  ground round the opening.
- After (storage/fix231/census-after.json): openings held by this fix, 0 proud; 8475 built: the top 0.01 under the
  highest ground round the opening (ground 74.70..75.31). What remains (126 proud, 93 buried) is FIX.232's.
- The census numbers were taken before the coordinator's MAPEDIT.45 round 3 re-bake of the Misty block; re-run on main
  after it lands for the final before/after (the coordinator's request).
- **Final, on main after MAPEDIT.45 round 3** (origin/main 9cb07196b, 2026-10-16; storage/fix231/main-before.json with
  sunk() switched off locally, main-after.json as landed): 996 ways in open country; proud more than 0.3: 213 before,
  128 after (the openings this fix sets: 85 of them, now 0); buried: 142 before, 93 after. Shady Place 8475 built: the
  pieces' top 74.76 over ground 72.60..73.21 before (2.16 over the lowest), 73.20 after (0.01 under the highest).
  What's left is FIX.232's (climbs 52, slopes 34, trees 27 proud; plus ways up and hand heights).
- The frame sits at the lowest ground over the opening (sunk, never proud); the lining's top follows the ground at the
  opening's four corners (`lining_tops()`, in the mesh cache key).

## Handoff / resume

Updated: 2026-10-16 (Europe, desktop)
Commit: landed on main as 9cb07196b (branch fix/ways-stand-proud, 8fa0ae596)
Implemented: `RoomWaysBuilder.sunk()`, `way_floor()`, `lining_tops()`, `view_ground()`; build() lowers the Way node
and records `way_sink_<dir>` on the view; `RoomExits.build_vertical_door()` lowers the lid with it; `Mesher.lining()`
takes corner tops.
Validation: quick gate 8 of 9 green; vertical_ways_smoke red, and it's red identically on origin/main 7f7f01277 (8 added, 13
removed; Misty Mountains, Lorien, Last Bridge Fortress), not from this change.
Next action: the user looks at 8475 and a sloped opening (8099) in the game.
Blockers / unverified: no rendered look; climbing a sunk way (the body's climb) not checked by eye; a stale claim
`havens` (2026-10-08) on src/runtime/rooms/map_room_view.gd, a file this fix leaves alone.
Proposed TODO / changelog text: "Ways down in open country stand in the ground: a hatch, hole or ladder is set into the
land round its opening instead of standing on a box over it (FIX.231; Shady Place 8475 stood 1.9 over the snow)."

Closed 2026-10-25 by the user ("Close FIX.159, 144 and 132; close fix 231 and 184").
