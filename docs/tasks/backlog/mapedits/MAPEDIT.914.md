---
id: "MAPEDIT.914"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ac54c2f6c9646b31394e7f9943de5ed9"
requested_at: "2026-11-17T14:03:00Z"
closed: "2026-11-27"
---

# MAPEDIT.914 — this and i think all western rooms shall have no walls.

## Request and captured context

```json
{
  "context": {
    "current_room": "1619",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1619"
  },
  "created_at": "2026-11-17T14:03:00Z",
  "description": "this and i think all western rooms shall have no walls.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ac54c2f6c9646b31394e7f9943de5ed9",
  "rooms": [
    {
      "authored": {
        "centre": [
          44,
          -81
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          44,
          -81,
          0
        ]
      },
      "key": "mume:10086676",
      "map_id": "1619",
      "mmapper_cell": [
        44,
        -81,
        0
      ],
      "name": "Rocky Crag"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:03:05.497Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the Rocky Crag 1619's closed sides (north, west, east) are low mossy rock (side line mapedit1119-havens-rocky-crag) and the north sides of the rooms west of it along the Gulf (Shipyard 1667, Spider Garden 1666, Spider Yard 1665, Fish Quay 1664) are shore (mapedit1119-havens-quay-shore), not a town wall (data/overlays/sides_hand.json). Read: "all western rooms" as the quay row west of the crag that faces the water. Unsure: if the wall the user saw is the town's own enclosure (FIX.57) and not a side kind, the side lines may not remove it; then needs code. Undo: delete the two lines. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> still walls

## Fix 2026-11-22 (branch fix/miniature-walls, walls worker)

Cause: data/overlays/sides_hand.json lines were read by the land's pass only; a frame's sides (the Grey Havens is an instance, space:the-grey-havens) never saw them, so mapedit1119-havens-rocky-crag and -quay-shore changed nothing, and the town ring stood on those sides anyway. Fix: the frames' worlds carry the hand lines (bake/side_frames.py lay(), storey_world()), and a hand line of a natural kind (rock, shore, cliff, reeds; not a wall, fence or hedge) on a side of a town's outline is a ring exception `hand` (bake/city_ring.py hand_open()). Tests: test_side_frames test_a_hand_line_decides_a_frames_side_as_the_lands, test_city_ring test_a_hand_lines_natural_kind_is_an_exception_its_built_kind_keeps_the_ring. Picture before (o914): ring wall and tower on the crag's north and west.
Pictures before: ../storage/tmp/walls (arch)/before1, before2. NEEDS THE LANDING BAKE (sides); not seen after.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 1619 still has tall brown cliff walls on the west and north sides.

Look at: 1619-side-west, 1619-close

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.914/1619-play-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.914/1619-side-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.914/1619-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.914/1619-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The Rocky Crag's sides are the room's cave-kit walls: a kit side never read the hand line (side_compose's chain and the frame's kit/course choice decide kit first). Fix: a hand line decides over a kit wall (bake/side_frames.py, side_compose.py). Offline (frame lay of the Grey Havens): 1619 north and west now low boulder fields (tops up to 2.2), no cave wall. Waits for the landing bake.
