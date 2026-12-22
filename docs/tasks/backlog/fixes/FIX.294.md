---
id: "FIX.294"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.294"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.294 — Mirrormere 16465/16466: a water room's side with a walkable exit to land gets an approachable shore, never a cliff
## Goal and scope

The user, 2026-10-25, at Mirrormere 16465 and 16466 (WATER, 391,-154 and 391,-153; west exits to 16291 and 16290, A Rocky Path in the
dale): "There in 16465 and 16466 the river coastlive looks totally unapproachable, but exit west is there and works very well in both
rooms." The words: "To the west, a rocky path travels north - south through the dale"; 16466: "the lake narrows, reaching between mountain
on the east and rocky shore to the west." Main's bake: high layered cliffs on both sides.

Rule, map-wide: a water room's side with a walkable exit to land gets an approachable shore (a rocky shore or bank one steps out onto),
never a cliff. The east side stays the mountain.

## Acceptance

- Every land room a compass exit (no CLIMB) walks into a room of water from stands at most `room_planes.shore_cap()` over it (1.2 x the
  tiles' stair threshold, 8 x the steeper class's G_WALK), so the side is walked as a ramp, not a stair or cliff; the hand's and built
  rooms are held as before.
- Mirrormere 16465 and 16466 west (16291, 16290): S sides, the path coming down to the lake; the east side stays the mountain.

## Validation

Proof bake: world_bake.py --from-stage fine_field on the combined trial's land run (bake-runs/20261025-174740-release-land, inputs release-bake.cSrLNP) into storage/tmp/fix294-295h/world; `world_bake.py --verify` clean (30 ok, no fail). Captures, before (main 6daf329da) and after: storage/tmp/page-2026-10-25-water/{before-main-6daf329da,after-h}/png/{mirror16465W,mirror16466W,curve110836,curve110836S}.png. Unit: `PYTHONHASHSEED=0 python3 -m unittest tests.test_shores`.

## Decisions and evidence

Census (water rooms' sides with a walkable compass exit to a land room a cell away, heights.json letters): main 2111 sides, 48 a stair or
cliff (T 45, C 3; 43 over 3 units, 21 over 6). After: 19 (T 16, C 3; 10 over 3, 4 over 6); Mirrormere 16465 W and 16466 W S (land
6.7 over the lake, was 9.3 and 12.7). Left: 14674/14675 Strange Cave (a cave, held), 16335/16322, 7191/7361 and a few where other
rules win (the solve's unmet walked shores: 5). (The census's total fell to 1980: land plates moved to their shrunk cores, FIX.295,
and some neighbours read past a cell.)
First tried in the floor stage (bake/hand.py, the specs' floors): the water stage's later levels differed, and 30 banks ended under their
water; the rule lives in the plane solve (tools/room_planes.py), against the water levels the tiles hold.

## Handoff / resume

Updated: 2026-10-25
Commit: fix/water-shores-squares
Implemented: the walked shore cap in the plane solve.
Validation: proof bake verify clean; captures; unit tests.
Next action: ride the next trial (map tier there).
Blockers / unverified: the map tier and Godot smokes on a bake.
Proposed TODO / changelog text: A lake or river room with a way out onto land has a shore you can step out onto, not a cliff.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
