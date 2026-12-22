---
id: "MAPEDIT.289"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1a21ccbe4b3a057b020f018d6828e210"
requested_at: "2026-10-31T23:33:17Z"
closed: "2026-11-15"
---

# MAPEDIT.289 — this may be a miniature or an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "2217",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2217"
  },
  "created_at": "2026-10-31T23:33:17Z",
  "description": "this may be a miniature or an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1a21ccbe4b3a057b020f018d6828e210",
  "rooms": [
    {
      "authored": {
        "centre": [
          134.0,
          -88.0
        ],
        "frame": "space:michel-delving",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:michel-delving",
        "position": [
          134.0,
          -88.0,
          0.0
        ]
      },
      "key": "mume:8490842",
      "map_id": "2217",
      "mmapper_cell": [
        134,
        -88,
        0
      ],
      "name": "The Mayor's Office"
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

Replaced by 290: no miniature or instance; the Mayor's Office 2217 is a world room (west half of cell 134,-88). Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
