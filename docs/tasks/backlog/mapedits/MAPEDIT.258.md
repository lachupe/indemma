---
id: "MAPEDIT.258"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0a2e68ad704f5576879e26a84075e556"
requested_at: "2026-10-31T23:07:50Z"
implementers: ["3e61842e-db1f-42a2-aa45-ac94872de9fd", "mapedit-258"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.258 — again, rocks in front of the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "110558",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110558"
  },
  "created_at": "2026-10-31T23:07:50Z",
  "description": "again, rocks in front of the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0a2e68ad704f5576879e26a84075e556",
  "rooms": [
    {
      "authored": {
        "centre": [
          54.0,
          -88.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          54.0,
          -88.0,
          0.414508312940598
        ]
      },
      "key": "mume:6630645",
      "map_id": "110558",
      "mmapper_cell": [
        54,
        -88,
        0
      ],
      "name": "Field above a River"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.169 (no rocks on ways). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.169.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.169 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

No rock stands on the way to the bridge in the world baked 2026-12-23 12:31 (main checkout data/world, side_pieces.bin). Way line y=-1408 from 110558 (x 864) west to the bridge 110559 (x 848), deck 7 wide: the nearest rocks are 6.0 units off the line: (855.4,-1401.2) 1.6 wide 2.24 high and (856.5,-1414.4) 0.88 wide, both edge 110702:east|; the south side's rocks (110558:south) start 6.8 off. They flank the bridge end, 12 units open between them. The bake already keeps a bridge corridor clear of side pieces (bake/side_pieces/way_clear.py, half width 6) and the run-time dressing keeps off exit ways (read in code, not seen). No change. Whether the flanking rocks still read as 'in front of' needs a picture: field-bridge:110558:orbit:90:0.6:22, field-bridge-eyes:110558:eyes:270

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
