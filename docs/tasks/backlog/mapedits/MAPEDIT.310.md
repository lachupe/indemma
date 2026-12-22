---
id: "MAPEDIT.310"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b5a7d92cffe9516bda6df56ed6d1a698"
requested_at: "2026-10-31T23:52:09Z"
closed: "2026-11-15"
---

# MAPEDIT.310 — the zone to the south would probably also still fit in the world at least the upper parts

## Request and captured context

```json
{
  "context": {
    "current_room": "3529",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3529"
  },
  "created_at": "2026-10-31T23:52:09Z",
  "description": "the zone to the south would probably also still fit in the world at least the upper parts",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b5a7d92cffe9516bda6df56ed6d1a698",
  "rooms": [
    {
      "authored": {
        "centre": [
          205.0,
          -81.0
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
          205.0,
          -81.0,
          2.2486412525177
        ]
      },
      "key": "mume:14150422",
      "map_id": "3529",
      "mmapper_cell": [
        205,
        -81,
        0
      ],
      "name": "Grassy Downs"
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

The Barrow-downs zone south of Grassy Downs fits whole (same rejection as 308), not only the upper parts; the way south of the room 119368 (205,-82) is a jump of 51 cells to (183,-111). Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
