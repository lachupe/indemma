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

- The user, 2026-12-18 (relayed by the coordinator, verbatim): "Yeah, but thats archway with a wall, not without it. And we had like 20 tickets about this problem, it is still not solved. So I hope new house kit will aid in this regard". An archway always comes with its wall, never alone; where the words name one (5621 "end of the hall") it is an arch set in the wall of that side, a wall piece carrying the arch.
- The house kit: FEAT.633 (Bree house kit, lab tools/house_lab, open) and FEAT.652 (castle, tower and elven kits on its mechanics, after FEAT.633) are not in the game yet. Until then the arch-in-wall piece is the existing kits' doorway wall: kit:wallkits/<kit>/gate (mannish, dwarven, numenorean, orcish, rough, timber), dungeonkit/gate, cavekit/gate, elven/gate-open. Dependency recorded: the 5621 arch in its wall waits on FEAT.633 or a placer for those gate pieces (Handoff).

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 0093f4e6a524eeb6219f54fd97c0b2bd (2026-12-17 21:07, the user's install) | 5621 Dark Hallway | "I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never" | <keep>/finds/request-pictures/0093f4e6a524eeb6219f54fd97c0b2bd.webp | a lone archway frame standing free in the vaulted hall, attached to no wall |

### Earlier arch tickets (the user's "like 20 tickets"; `rg -il 'archway|arch' docs/tasks/backlog`, by title)

| Ticket | Room | Status |
|---|---|---|
| FIX.68 | an archway leading somewhere stood loose in the room | done |
| FIX.133 | farm house off the Old Farm Track, a stone arch | done |
| FIX.530 | towns: an archway with no wall | done |
| FIX.635 | 16026, dark arch over water | done |
| FIX.896 | 117667 Bree north, a lone stone arch | open |
| FIX.1195 | a doorway's arch centred on one wall | open |
| FEAT.97 | every archway reviewed | open |
| MAPEDIT.180 | 39 | done |
| MAPEDIT.709 | 34062 | done |
| MAPEDIT.712 | 3777 | open |
| MAPEDIT.728 | 5048 | open |
| MAPEDIT.800 | 66 | done |
| MAPEDIT.801 | 68 | done |
| MAPEDIT.806 | 17240 | open |
| MAPEDIT.1047 | 105930 | done |
| MAPEDIT.1120 | 97368 | done |
| MAPEDIT.1182 | 5622 | done |
| MAPEDIT.1242 | 3857 | open |
| MAPEDIT.1438 | 5621 | needs-verification |

## Cause and what changed (branch fix/1241-no-single-arch-1217)

- 5621's lone arch is a reading archway with no side (`where: end of the hall`): bake/props/decide.py kept a doorway kind with no side, or on a side with no way out, as a loose prop ("no way out there: stands free"), and the client turned it with ArchBearing.face_loose. Now an arch kind is placed only as `kind@side` on a side with a way out; anything else ends `decided:no_wall`. A non-opening arch kind (`along_way` in data/props/rules.json: the grown and root arches) is never placed loose either. ArchBearing (src/runtime/rooms/arch_bearing.gd, its smoke) is deleted.
- The three hand showcase arches standing loose in data/overlays/layout_hand.json (3200, 96229, 96231; FEAT.67) are removed.
- The way frame's exemption for a free arch (side_frame.frame_stands(): free_arch(), MAPEDIT.807, an arch between two open city squares or beyond a drop with no course) is removed: a frame stands only where a course of its side stands, the land closes it, or a ford.
- Contract test tests/test_never_a_lone_arch.py: over every arch kind (registry `opening` builder and rules `along_way`) the bake places none without a side; no hand layer stands one loose; a way frame with no course never stands; the made world's loose arches ratchet (LONE_MOST 90, today's bake; 0 after the next bake, lower it then).

## Census (today's world, before the bake)

- baked_props: 90 rooms with a loose `archway` (5621 Dark Hallway, 104155, 109452, 11012, 110545, 110946, 111191, 111721, 113369, ...); 802 `archway@side` and 8 `portcullis@side` (kept); 4 `arch_ring` (kept).
- Hand layer: 3 loose showcase arches (removed).
- Way frames (edges with an entrance frame, side_pieces.bin): arch 149, arch_open 17, kit_doorway 89, posts 3, none 299; 48 arches drawn by the client (RoomArches, not side-drawn). Every side-drawn arch edge has some non-frame piece on it today.

## Round 2 (2026-12-18, the review R1-R5 and the user's words)

- R3: side_frame.frame_stands(rec, ps, uc, land_closed) stands an arch or doorway frame (frame arch, arch_open, posts_lintel; type archway, gateway) only with course on both sides of the gap's middle `uc` (side_pieces.entrance_gap()); callers side_pieces.py and side_small.py pass it.
- R2: RoomArches.stand stands the client's edge arch only in a wall: a kit wall's bare gap (kit_way "-") or the room's own wall where the bake draws no side; a side the bake draws with no kit is the bake frame's decision, a side with no wall ("none") stands none. tests/arches_smoke.gd: the arch rooms are walled (INDOORS), a meadow arch stands none.
- R4: arch_ring is no kind any more: rules.json kind and reading row arch-ring-desc removed, registry row an alias to archway (kept to a side, decided:no_wall otherwise), the 5 stored readings (4 rooms) rewritten to archway, KIND_FIX maps it. The free arches of gems_hand.json removed: 5622's mannish arch, its arch fragment, the Rivendell vale's elven arch part. Tharbad's p1_gate_arch parts stay: they stand on its curtain line.
- R1: tests/test_never_a_lone_arch.py: no gem stands an arch model outside its curtain line; no kind draws a ring of arches.
- R5: stale texts fixed (side_frame.frame_of, room_arches.gd header, docs/current/room-kinds.md).

## Round 3 (2026-12-18)

- One decider for the client's edge arch: bake/side_pieces/side_frame.py arch_stands(edge, pieces, middle) stands it only with wall course (no frame, lintel, ford, kit_door, kit_mouth) on both sides of the side's middle (walled_both_sides(), shared with frame_stands()). side_pieces.run() returns the keys as `arches`; side_frames.encode writes them in side_pieces.bin's header; SidePieces.arch_stands / RoomBuild.arch_stands read them; RoomArches stands an arch only there (its own wall check, drawn_by_bake and boundary_styles, deleted; the fact row forbids them back). A side the bake draws no course for gets no client arch.
- Drawn census (tests/test_never_a_lone_arch.py, side_pieces.bin): an arch frame piece of a framed entrance, or a kit_door piece, without course on both sides. Today: 14 arch frame pieces, all walled; 2309 kit_door pieces walled, 1 lone: 96683:north|96979:south, a kit:wallkits/dwarven/gate with only kit_post corners on one side (LONE_PIECES_MOST 1, ratchet down only). A fixture test checks the census itself.
- Fact row prop.arch: the decider, readers room_arches.gd, room_build.gd, side_pieces.gd; guards test_side_frame.py, arches_smoke.gd; drawn_check the census.

## Question

1. 5621 Dark Hallway "a low arch at its end" (`where: end of the hall`): the room has a way out on all four sides (north 119746, east 5620, south 5622, west 103161), so there is no blind wall to carry the arch, and the words do not say which way is the hall's end. Which side should carry it? South (toward 5622's collapsed end) is the guess, but it is a look choice. Today: decided:no_wall, no arch.
2. A reading archway on a side with no way out (5622 south, MAPEDIT.1182: "the archway in this room is supposed to stand south and be collapsed by the debris"): a wall piece carrying the arch on a side with no way means the gate piece's opening leads nowhere. Should it stand as the kit gate with its gap filled (a blocked or blind arch), as a broken gate piece under the debris, or wait for the house kit's arch-in-wall piece (FEAT.633, then FEAT.652)? No existing kit has a blind or collapsed gate piece, and the side stage has no placer for a gate piece on a side with no way; that placer is the part that waits on this answer.

## Kept, and why

- Kit doorway pieces (kit_door, kit_mouth): stand with their kit's wall modules or not at all (side_kits.layout()).
- Tharbad's two p1_gate_arch parts: in the curtain wall's line.

## Handoff / resume

Updated: 2026-12-18 CET
Commit: fix/1241-no-single-arch-1217 (see the branch tip), WIP
Implemented: round 1 (props bake no_wall, way frame, contract test, fact row), round 2 and round 3 above (one bake decider for the client arch, the drawn census).
Validation: tests/test_never_a_lone_arch.py, test_side_frame, test_leaf_seat, test_mouth_frames, test_props_bake, test_fact_owners; tests/arches_smoke.gd headless.
Next action: the answers to the Question (5621's side; the blind or collapsed arch on a side with no way, 5622), then the side-stage placer for a kit gate piece on that side (or FEAT.633's arch-in-wall piece); the bake (NEEDS BAKE: side_pieces.bin's header `arches` is new, until then RoomArches stands no client arch), then LONE_MOST to 0, LONE_PIECES_MOST to 0 once 96683 north is fixed, and the pictures of 5621 and 5622.
Blockers / unverified: no bake, no pictures; how many client arches and way frames the both-sides rule drops is known only after the bake; 96683:north|96979:south (a dwarven gate with posts only on one side) is the one lone kit door, cause not looked into.
