---
id: "MAPEDIT.602"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4de921becc5e3a10ada7d1d24d54d57c"
requested_at: "2026-11-13T19:03:47Z"
closed: "2026-11-27"
---

# MAPEDIT.602 — There still should be a wall to the south, as well as in western room

## Request and captured context

```json
{
  "context": {
    "current_room": "3853",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3853"
  },
  "created_at": "2026-11-13T19:03:47Z",
  "description": "There still should be a wall to the south, as well as in western room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4de921becc5e3a10ada7d1d24d54d57c",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -12.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216.0,
          -12.0,
          0.0
        ]
      },
      "key": "mume:9103815",
      "map_id": "3853",
      "mmapper_cell": [
        216,
        -12,
        0
      ],
      "name": "Overgrown Ruins"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage 2026-11-14 (arch)

Put back (code): the south side of the Overgrown Ruins 3853 and of the Ruined Park 3851 west of it have no exit, yet are drawn open: the class FIX.496 (a side drawn open where the room has no exit). No layout change helps; the rooms stand in their MMapper cells.

## Walls worker round 3, 2026-11-22

The user, 2026-11-22: "I guess bring the wall back closer, likely everywhere". Done on fix/miniature-walls: Fornost's own ring line (bake/city_ring.py GAP 6.0, 2026-11-17) is gone, every town's ring stands OUT (2.2) out of its outline again, with its gates where the exits are; and a room's kit posts no longer stand alone at the corners of a street's side the ring took (bake/side_kits.py lay_posts(), city_ring.is_ring_piece(); the two lone pillars on 3853's south line, picture o602). No other town had a gap of its own. Tests: test_city_ring Gap, test_side_kits test_no_post_at_the_corners_of_a_side_the_ring_took. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The south wall of 3853 and the western room's walls are there, but the south wall shows a see-through slit of sky between two wall segments.

Look at: 3853-side-south, centre right seam

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-play-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-side-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.602/3853-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The ring stood back on the common line; the slit was between two ring modules laid 2% over their slot, the models' ends leaving light between. Fix: modules overlap 8% (bake/city_ring.py MODULE_OVERLAP). Waits for the landing bake.
