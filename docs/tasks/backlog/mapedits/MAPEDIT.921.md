---
id: "MAPEDIT.921"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fc93a31b1eb215e54a389032f486f0f2"
requested_at: "2026-11-17T14:17:30Z"
closed: "2026-12-12"
---

# MAPEDIT.921 — this room has to be normal size room, also without a fake building to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-11-17T14:17:30Z",
  "description": "this room has to be normal size room, also without a fake building to the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fc93a31b1eb215e54a389032f486f0f2",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          3,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:17:36.389Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Outside the South Gate of Tharbad 11602 is one normal cell again, at 212,-198 straight south of Inside the South Gate 11507 (its way north), not FIX.540's three-cell strip (tools/place_by_hand/hand_20261119_tharbad.json). Undo: drop this line of the spec and apply it (FIX.540's line in hand_20261115_tharbad.json comes back with --force).
Left 2026-11-19: needs code: the fake building east (the two empty cells 213-214,-198 drawn as a closed house) is FIX.565; until it lands the house shows again east of the room. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still walls

Capture rooms: 11602

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East side still shows a walled, roofed building-like enclosure around the room (walls and roof east); room not a plain normal-size room without fake building

Look at: 11602 east side view; confirm walls/roof gone

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.921/11602-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.921/11602-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.921/11602-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
