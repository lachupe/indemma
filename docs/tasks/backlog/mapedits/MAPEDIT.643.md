---
id: "MAPEDIT.643"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eae26571a60b6998bfaa4de2976a449a"
requested_at: "2026-11-13T20:26:14Z"
closed: "2026-11-14"
---

# MAPEDIT.643 — place everything in this room in an intance instead. I mean from here to the exit E S S E E E S E

## Request and captured context

```json
{
  "context": {
    "current_room": "117803",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117803"
  },
  "created_at": "2026-11-13T20:26:14Z",
  "description": "place everything in this room in an intance instead. I mean from here to the exit E S S E E E S E",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "eae26571a60b6998bfaa4de2976a449a",
  "rooms": [
    {
      "authored": {
        "centre": [
          229.0,
          -47.0
        ],
        "frame": "space:camp-in-the-rolling-hills",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          228.0,
          -60.0,
          0.97656524181366
        ]
      },
      "key": "mume:6745393",
      "map_id": "117803",
      "mmapper_cell": [
        229,
        -47,
        0
      ],
      "name": "Foothills"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The camp from Foothills 117803 to the Well-trodden Path 117935 (and its way east to Steep-walled Gully 117818: east, south, south, east, east, east, south, east) is an instance in its cell (228,-60) east of High Rolling Plain 117802, not a miniature: display instance in tools/place_by_hand/mapedit28_decaying_tower.json (space:map:117803) and the same in the layer's space:camp-in-the-rolling-hills. Undo: display back to miniature in both. Visual acceptance: pending.
