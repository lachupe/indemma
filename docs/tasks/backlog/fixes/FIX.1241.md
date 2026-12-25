---
id: "FIX.1241"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_never_a_lone_arch.py passes"}
topic_plan: "self"
fast_check: "tests/test_never_a_lone_arch.py and tests/test_props_bake.py"
deep_check: "after the bake: LONE_MOST 0 and a picture of 5621 Dark Hallway with no free arch"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
landed: "5c999d3f6f05 2026-12-18"
requests: ["0093f4e6a524eeb6219f54fd97c0b2bd"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

- 5621's lone arch is a reading archway with no side (`where: end of the hall`): bake/props/decide.py kept a doorway kind with no side, or on a side with no way out, as a loose prop ("no way out there: stands free"), and the client turned it with ArchBearing.face_loose. Now an arch kind is placed only as `kind@side` (Round 4: on a side with no way out it is a blind arch); one with no side ends `decided:no_wall`. A non-opening arch kind (`along_way` in data/props/rules.json: the grown and root arches) is never placed loose either. ArchBearing (src/runtime/rooms/arch_bearing.gd, its smoke) is deleted.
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

## Answers 2026-12-18

- Q2, the user, 2026-12-18: "Blind arch in wall (Recommended)". Option text: "Today's kit gate piece set in the wall with its opening filled by wall: an arch shape in the wall, nothing to walk through. One rule for every such side; the house kit's piece replaces it later."
- Q1, decided by the Stabilize session (project rule: decide from the reading and record why): 5621's "a low arch at its end" goes south, over the way to 5622, in that side's wall. Why: 5622 is the hall's collapsed end, MAPEDIT.1182 puts the archway's ruin south, and an arch over a way out in its wall is allowed.

## Round 4 (2026-12-18, the answers)

- bake/props/decide.py: a reading archway with a side is kept as `kind@side` also on a side with no way out (the blind arch); one with no side still ends decided:no_wall.
- bake/edges: decide_closed() writes the closed side's doorway_prop (step.py, records.py); doors.doorway_prop() makes no loose arch on an into-space or no-passage side; kit_face.blind() gives a closed side with a standing arch prop the kit's gate piece as `blind` (family_of(), worn_file() shared with doorway()).
- bake/side_pieces/side_kits.py: the one placer. blind_of() keeps the blind arch when its gap is free of other gaps; modules() lays the gate piece at L/2 with a wall module across its gap and the walls on both sides; way_piece() and door_mesh() share piece_mesh().
- data/overlays/readings.json: hand adds for 5621 (archway@south, its lamp) and 5622 (archway@south, rubble@south), curated, each with its why.
- Tests: tests/test_never_a_lone_arch.py (an archway on a blank side keeps its side; kit_face.blind on fixtures; a blind arch lays with course on both sides and wall across its gap); tests/test_props_bake.py drops the old blank-side no_wall case.
- 96683:north|96979:south: a way's kit door (exits on both sides) with posts on one side, not a reading arch on a blank side; another class, cause not looked into.

## Question (answered above)

1. 5621 Dark Hallway "a low arch at its end" (`where: end of the hall`): the room has a way out on all four sides (north 119746, east 5620, south 5622, west 103161), so there is no blind wall to carry the arch, and the words do not say which way is the hall's end. Which side should carry it? South (toward 5622's collapsed end) is the guess, but it is a look choice. Today: decided:no_wall, no arch.
2. A reading archway on a side with no way out (5622 south, MAPEDIT.1182: "the archway in this room is supposed to stand south and be collapsed by the debris"): a wall piece carrying the arch on a side with no way means the gate piece's opening leads nowhere. Should it stand as the kit gate with its gap filled (a blocked or blind arch), as a broken gate piece under the debris, or wait for the house kit's arch-in-wall piece (FEAT.633, then FEAT.652)? No existing kit has a blind or collapsed gate piece, and the side stage has no placer for a gate piece on a side with no way; that placer is the part that waits on this answer.

## Kept, and why

- Kit doorway pieces (kit_door, kit_mouth): stand with their kit's wall modules or not at all (side_kits.layout()).
- Tharbad's two p1_gate_arch parts: in the curtain wall's line.

## Handoff / resume

Updated: 2026-12-18 CET
Commit: fix/1241-no-single-arch-1217 (see the branch tip), complete apart from the bake proof
Implemented: rounds 1-4 above (props bake, way frame, one client arch decider, drawn census, the blind arch placer and 5621/5622 hand data).
Validation: tests/test_never_a_lone_arch.py, test_props_bake, test_side_frame, test_side_kits, test_edges_doorways, test_edges_kits, test_leaf_seat, test_mouth_frames, test_fact_owners, the readings tests; tests/arches_smoke.gd headless.
Next action: the bake (NEEDS BAKE: props, edges, side pieces; side_pieces.bin's header `arches` is new, until then RoomArches stands no client arch); then LONE_MOST to 0, pictures of 5621 (arch over its south way) and 5622 (blind arch in its south wall).
Blockers / unverified: no bake, no pictures; the counts of blind arches and of client arches and way frames the both-sides rule drops are known only after the bake; LONE_PIECES_MOST stays 1 until 96683:north|96979:south is fixed (a new ticket).

## Carried over from FIX.896 (2026-12-21)

Capture room 117667 from above, facing north: no frame on the north side; show where the archway stands. The room's words say "A large wooden archway marks the entrance to the Westhill" while stone is drawn, and it stands in a corner, not over the entrance.

## Independent review

Reviewer: indemma-reviewer, 2026-12-18. Judged SHA: 287db6143c. It contains the landed commit 5c999d3f6f. Verdict: LAND, on condition that a ticket for 96683 north is filed and the bake follows. The ticket was filed as FIX.1256 (dwarven gate at 96683). Original: <storage>/ticket-analysis-1216/review-1241.md.

## Left open by the review 2026-12-22

Today's world holds 0 loose arches, but LONE_MOST in tests/test_never_a_lone_arch.py is still 90, so they could return unseen. Missing: lower it to 0; the picture of 5621 from the camera stored in request 0093f4e6. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 0093f4e6a524eeb6219f54fd97c0b2bd)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
