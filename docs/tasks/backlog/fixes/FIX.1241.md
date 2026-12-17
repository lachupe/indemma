---
id: "FIX.1241"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_never_a_lone_arch.py passes"}
topic_plan: "self"
fast_check: "tests/test_never_a_lone_arch.py and tests/test_props_bake.py"
deep_check: "after the bake: LONE_MOST 0 and a picture of 5621 Dark Hallway with no free arch"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
stage: "gate"
branch: "fix/1241-no-single-arch-1217"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-17T22:58:00Z"}
---

# FIX.1241 — Never a single archway: a lone archway frame stands free in a room, on no wall (5621 Dark Hallway; the user's hard rule)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 5621 Dark Hallway: "I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never" (request 0093f4e6a524eeb6219f54fd97c0b2bd, picture <keep>/finds/request-pictures/0093f4e6a524eeb6219f54fd97c0b2bd.webp: a lone archway frame standing free in the vaulted hall, attached to no wall).
Outcome: ADR 0427 (the user, 2026-12-17): never a single archway anywhere. An arch or doorway frame piece is drawn only inside a wall standing on both its sides; where none stands, no arch piece is placed. Root class: find every writer that places an arch piece (way frames, doorway pieces of the kits, entrance pieces) and make the wall on both sides a condition of the one placer; a census over the drawn world forbids any lone arch.
Depends on: FIX.896 (a lone stone arch at Bree 117667 north: one case); FIX.1195 (a doorway's arch centred on one wall); FIX.1221 (a doorway piece several kits lay).
Constraints: ADR 0427 (decided here), revising ADR 0038 in part; ADR 0083 (caves: no arch objects).

Fact and owner: `prop.arch` (new row, docs/contracts/facts.json), owner bake/props/decide.py:one; the way frame stays side.frame (bake/side_pieces/side_frame.py:frame_stands, FIX.833).

## Acceptance

- 5621: no free-standing archway in the hall.
- A census test over the release world: 0 arch or doorway frame pieces without wall on both sides (ratchet to 0).

## Validation

tests/test_never_a_lone_arch.py (the rule over every arch kind, the hand layers, the way frame, and the made world falling to 0 after the bake); picture of 5621 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 0093f4e6a524eeb6219f54fd97c0b2bd (2026-12-17 21:07, the user's install) | 5621 Dark Hallway | "I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never" | <keep>/finds/request-pictures/0093f4e6a524eeb6219f54fd97c0b2bd.webp | a lone archway frame standing free in the vaulted hall, attached to no wall |

## Cause and what changed (branch fix/1241-no-single-arch-1217)

- 5621's lone arch is a reading archway with no side (`where: end of the hall`): bake/props/decide.py kept a doorway kind with no side, or on a side with no way out, as a loose prop ("no way out there: stands free"), and the client turned it with ArchBearing.face_loose. Now an arch kind is placed only as `kind@side` on a side with a way out; anything else ends `decided:no_wall`. A non-opening arch kind (`along_way` in data/props/rules.json: the grown and root arches) is never placed loose either. ArchBearing (src/runtime/rooms/arch_bearing.gd, its smoke) is deleted.
- The three hand showcase arches standing loose in data/overlays/layout_hand.json (3200, 96229, 96231; FEAT.67) are removed.
- The way frame's exemption for a free arch (side_frame.frame_stands(): free_arch(), MAPEDIT.807, an arch between two open city squares or beyond a drop with no course) is removed: a frame stands only where a course of its side stands, the land closes it, or a ford.
- Contract test tests/test_never_a_lone_arch.py: over every arch kind (registry `opening` builder and rules `along_way`) the bake places none without a side; no hand layer stands one loose; a way frame with no course never stands; the made world's loose arches ratchet (LONE_MOST 90, today's bake; 0 after the next bake, lower it then).

## Census (today's world, before the bake)

- baked_props: 90 rooms with a loose `archway` (5621 Dark Hallway, 104155, 109452, 11012, 110545, 110946, 111191, 111721, 113369, ...); 802 `archway@side` and 8 `portcullis@side` (kept); 4 `arch_ring` (kept).
- Hand layer: 3 loose showcase arches (removed).
- Way frames (edges with an entrance frame, side_pieces.bin): arch 149, arch_open 17, kit_doorway 89, posts 3, none 299; 48 arches drawn by the client (RoomArches, not side-drawn). Every side-drawn arch edge has some non-frame piece on it today.

## Kept, and why

- `arch_ring` (MAPEDIT.90, 4 rooms: the words name a ring of seven arches): a ring standing on the ground, no doorway.
- Amon Sul's arch fragment: a ruin piece, not a doorway.
- Kit doorway pieces (kit_door, kit_mouth): stand with their kit's wall modules or not at all (side_kits.layout()).
- Side arches in a course or with R2's flank, `arch_open` in a hedge, fence or wood course: the wall stands either side.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: fix/1241-no-single-arch-1217 (see the branch tip)
Implemented: the rule at its two sources (props bake, way frame), old paths deleted, the contract test, the fact row.
Validation: tests/test_never_a_lone_arch.py, tests/test_props_bake.py, tests/test_side_frame.py and the side and edge tests pass; quick_gate plain.
Next action: the bake (NEEDS BAKE); then lower LONE_MOST to 0 and take the picture of 5621.
Blockers / unverified: no bake, no after-picture; the drawn side-pieces census is not in the test (it checks some piece on the edge, not a wall on both sides); the 48 client-drawn edge arches (RoomArches) are not checked for walls on both sides.
