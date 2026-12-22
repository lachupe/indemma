---
id: "MAPEDIT.738"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "443379095ac818423876e57d2e031935"
requested_at: "2026-11-14T16:14:13Z"
closed: "2026-12-12"
---

# MAPEDIT.738 — when coming from the north char lands almost in the air, at the very edge on the north side. the roo

## Request and captured context

```json
{
  "context": {
    "current_room": "5407",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5407"
  },
  "created_at": "2026-11-14T16:14:13Z",
  "description": "when coming from the north char lands almost in the air, at the very edge on the north side. the room could be a little bit smoother",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "443379095ac818423876e57d2e031935",
  "rooms": [
    {
      "authored": {
        "centre": [
          296,
          -81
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
          296,
          -81,
          1.07124662399292
        ]
      },
      "key": "mume:2336283",
      "map_id": "5407",
      "mmapper_cell": [
        298,
        -84,
        0
      ],
      "name": "A Small Levee"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:14:19.239Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: a body walking in by a side stopped PLAYER_INSET (3 units) in from the middle whatever the room's plate is; 5407's
plate reaches about 2 units north, so from the north the body stood down the levee's face, 3.4 under the floor ("lands almost
in the air, at the very edge"). Fix: the walk-in spot is held on the room's plate where the land holds the room, as the stand
spots already were (RoomArea.walked_in(), RoomGround.clip_slot()); from the north it now stops at (0, -0.3) on the floor 4.93.
Left: from the south the spot is inside a large bush of the scatter (passable dressing, not ground).

Probe: `tools/arrival_spots_probe.gd --rooms=5407` (every way in: feet on the drawn ground, no solid crossed); test
`tests/arrival_spots_smoke.gd` (fast). Pictures before/after (off screen, arch): `storage/tmp/brokenground/before/a5407.png`,
`storage/tmp/brokenground/a5/b5407.png`. Code only, no data: undo is reverting the branch.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 5407 is still a raised faceted platform with sharp bevelled edges; the player stands right at its north rim, at the gap between two tall rock slabs, so arriving from the north still lands at the edge.

Look at: 5407-close, 5407-side-north

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.738/5407-play-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.738/5407-side-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.738/5407-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.738/5407-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/broken-ground gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
