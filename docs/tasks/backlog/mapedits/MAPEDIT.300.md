---
id: "MAPEDIT.300"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a3c2d5c274625e8921ffedec37ed626"
requested_at: "2026-10-31T23:44:12Z"
closed: "2026-11-15"
---

# MAPEDIT.300 — this piece probably needs to be a miniature or instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17234",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17234"
  },
  "created_at": "2026-10-31T23:44:12Z",
  "description": "this piece probably needs to be a miniature or instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a3c2d5c274625e8921ffedec37ed626",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -61.0
        ],
        "frame": "space:a-landing",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          186.0,
          -63.0,
          1.35699725151062
        ]
      },
      "key": "mume:1965948",
      "map_id": "17234",
      "mmapper_cell": [
        184,
        -61,
        0
      ],
      "name": "Village Square of Dwaling"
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

Village Square 17234 is a world room at (184,-61); the fit worked, so no miniature or instance. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
