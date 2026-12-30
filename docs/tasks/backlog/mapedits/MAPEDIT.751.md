---
id: "MAPEDIT.751"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "AGY mapedits+fixes"
request_id: "72e75dfca2122748bb07a85269dc0cd5"
requested_at: "2026-11-14T16:43:14Z"
review: {"reviewer": "0bb0640f-4da6-4d4e-960a-9ec2f0f9d41f", "model": "inherit", "day": "2026-12-27", "sha": "ddb548d154", "verdict": "land", "check": ["test_side_pieces.py", "test_wall_slopes.py", "test_side_stones.py", "test_side_sparse.py", "test_closed_sides_look.py"], "remaining": "cause (b) side_rise.FALL=1.5 ditch height on 117141 west; post-bake visual check", "source": "storage/reviews/MAPEDIT.751-ddb548d154.md", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["13927d6c-bc79-4fc5-b259-a0a893c88531", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "8e6e850d-ae1f-4f81-a3ea-1b8d1f3321f9", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "AGY mapedits+fixes", "Mapedit orphans", "Mapedits", "a9a91e17-df8f-46ad-abdc-539d15cf2989", "mapedit-745"]
stage: "handed-over"
branch: "mapedit/751-ditch-side-gap-1227@ddb548d154"
worktree: "mume3d-mapedit-751"
stage_note: "Side tests and landing gate passed; needs bake 7s"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-mapedit-751", "branch": "mapedit/751-ditch-side-gap-1227@ddb548d154", "started": "2026-12-27T09:59:16Z"}
---

# MAPEDIT.751 — exit west is fully open

## Request and captured context

```json
{
  "context": {
    "current_room": "117141",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117141"
  },
  "created_at": "2026-11-14T16:43:14Z",
  "description": "exit west is fully open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "72e75dfca2122748bb07a85269dc0cd5",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
          -44
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          219,
          -44,
          1.30901837348938
        ]
      },
      "key": "mume:8928178",
      "map_id": "117141",
      "mmapper_cell": [
        219,
        -44,
        0
      ],
      "name": "Black Tower on an Isolated Badland"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:43:19.484Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Cause: 117141:west|117161:east is a scree course (picture o751: scattered pale heaps). Fix on fix/miniature-walls (bake, waits for the landing bake): a scree heap closes over its crest only (bake/side_checks.py HEAP_CREST 0.6 of its base), so the closed-side check sees the gaps between the cones and fills them (more heaps and boulders) until no gap of 0.9 is left crest to crest; test tests/test_side_pieces.py test_a_scree_course_closes_crest_to_crest. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> West of 117141 is still a low, gappy line of pale pyramid scree and scattered boulders with a ditch and a dark hole; reads open.

Look at: 117141-side-west, 117141-play-west

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.751/117141-play-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.751/117141-side-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.751/117141-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.751/117141-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

As MAPEDIT.624. Offline: 117141 west 14 crag rocks up to 3.8 tall, widest gap 0.57. Waits for the landing bake.

## Scree, reworked by the user's word (2026-11-22, fix/walls-2)

The user: "May we find out WHY it is walkable in this cases? And fit the problem here? ... make it higher and taller". The rock-instead-of-scree rule is reverted. Why these sides read walkable, measured on the ef78 land (all 443 scree courses on the land): every scree course stands about 1.2 tall (the median), whatever the land does; on 117226 north, 5806 east and 117141 west the land is flat across the side (mean step 0.3-0.8 over 8 units), on 118019 east and 5245 south a walkable 1.8-2.3, so the knee-high cones are the whole barrier, with gaps (3.2 at 5245, where the bake counted the gentle slope as closing). Rule (bake/side_scree.py): a scree course on a side whose land steps less than 4.0 across it closes its whole line by itself, its heaps 1.9 tall where the step is under 2.0 and graded down to the old height at 4.0; where the land steps more the scree is unchanged. Offline on the ef78 land: 117141 west heaps 1.9, widest gap 0.23. Map-wide it changes 346 of 443 scree courses (273 to the full 1.9), 97 unchanged. Tests: tests/test_side_scree.py. Waits for the landing bake.

## Scree, by Fable's decision (2026-11-22, fix/walls-2; replaces the 1.9-height rule)

117141 west: level, its words "an old, hay-covered stonewall" (the words now read "stonewall" as one word) give a dry-stone wall with thickets (widest gap 0.89). Rule (bake/side_scree.py, side_compose fine_open, side_pieces fine_land branch): on a ridge's or escarpment's side the land does not close, scree stays only at the foot of a real rise (the land 2-6 units beyond stands 1.0 over the line and never falls 1.0); on level land the side lays the closure its words name (stone wall, hedge, fence: STAGE 1), on a drop or dip its course stands on the room's rim. STAGE 1 changes 89 of the 304 scree sides of the land (13 level with a named closure, 76 on a drop or dip); the 210 level sides with no closure words stay as they are, a sample of 12 pictured for the user (../storage/tmp/walls/level-sample on arch: 14336 east, 5319 north, 14723 south, 114002 north, 2031 south, 2123 north, 21158 west, 2504 north, 14441 south, 110500 east, 2098 east, 20839 north). Offline on the ef78 world; waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> West is a waist-high dry-stone wall with an open gap on its left where a ditch runs through to the field beyond; the room's tower is an untextured black block.

Look at: 117141-side-west (left gap), 117141-close (black tower)

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.751/117141-play-west.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.751/117141-side-west.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.751/117141-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.751/117141-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Not fully met; nothing for a map edit to change. Baked data of 2026-12-23 12:31: 117141 west is a dry-stone wall, 1.7 over its own foot on 94% of the side (2026-12-21: 0%). Left: (1) a slot about 0.65 wide with nothing from ground to sky where the ditch is deepest, near the south end (world y -711.6 to -710.95), allowed because close_side fills only gaps of 0.9 or more; this fits the gap the verifier saw on 2026-11-22. (2) The land at the line falls 4 units under the room's floor (5.94), so the southern part stands under eye height as seen from the floor (59% of the side closed at floor+1.7). Both are in bake/side_pieces (House kit), not edited here. Branch claude/mapedit-745-f289b5 @ 240a21927b, no commit.

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). West of 117141 has a dry-stone wall. At one end it follows the ground down into a ditch, where it reads low. Not judged by the user.

## Independent review 2026-12-27 · ddb548d154 · 0bb0640f-4da6-4d4e-960a-9ec2f0f9d41f

- reviewer: 0bb0640f-4da6-4d4e-960a-9ec2f0f9d41f
- model: inherit
- day: 2026-12-27
- sha: ddb548d154
- verdict: land
- check: test_side_pieces.py, test_wall_slopes.py, test_side_stones.py, test_side_sparse.py, test_closed_sides_look.py
- remaining: cause (b) side_rise.FALL=1.5 ditch height on 117141 west; post-bake visual check
- source: storage/reviews/MAPEDIT.751-ddb548d154.md
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989

## Note 2026-12-30

Picture check 2026-12-30 (main 595e56391a, storage/topics/mapfix-1230/shots2/MAPEDIT.751): the west side of 117141 is closed from end to end by the dry-stone wall, without the gap of 2026-11-22 (117141-side-west.png, 117141-close.png). At the south end the wall follows the ground into the ditch and reads about knee high from the room's floor.
