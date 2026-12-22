---
id: "MAPEDIT.1016"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6dfc09f5994a9b2f42e060f797a04322"
requested_at: "2026-11-18T23:42:37Z"
closed: "2026-12-12"
---

# MAPEDIT.1016 — make this place an instance. also place all rooms (east and down and whole that level) below this ro

## Request and captured context

```json
{
  "context": {
    "current_room": "9204",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9204"
  },
  "created_at": "2026-11-18T23:42:37Z",
  "description": "make this place an instance. also place all rooms (east and down and whole that level) below this room, though keep the layout. ie. room down is south and down, the rest follows E N N E W",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6dfc09f5994a9b2f42e060f797a04322",
  "rooms": [
    {
      "authored": {
        "centre": [
          489,
          -68
        ],
        "frame": "space:an-ancient-cellar",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:an-ancient-cellar",
        "position": [
          489,
          -68,
          -1
        ]
      },
      "key": "mume:4608402",
      "map_id": "9204",
      "mmapper_cell": [
        489,
        -68,
        -1
      ],
      "name": "An Ancient Cellar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:42:43.052Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:an-ancient-cellar is an instance (display instance); the rooms behind the cellar (Flooded Basement 9203, Flooded Escape Route 9202, An Escape Route 9201, Battered Escape Route 9199, The Storage Chamber 9200, Collapsed Escape Route 9198) stand one storey under An Ancient Cellar 9204 at their map places, the way laid out as the user wrote it (down = south and down, then E N N E W). The cellar's one-way east into 9201 now steps down a storey. Spec tools/place_by_hand/hand_20261119_anduin_vales.json. Undo: drop the six room lines and the space's display, apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Yaaah, now when you stand in 9204 you cannot see the rooms below it. Why cant we?

Capture rooms: 9204, 1016

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> In 9204 the room floats in black with no rooms visible below it, the same complaint.

Look at: 9204 from above looking down through the floor to the rooms below

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1016/9204-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1016/9204-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1016/9204-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
