---
id: "MAPEDIT.773"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fcdce82ad24f7128dfe4ddb353e780ac"
requested_at: "2026-11-14T18:51:18Z"
closed: "2026-11-20"
---

# MAPEDIT.773 — this and western rooms are an instance, instance should be placed exactly in the middle between nort

## Request and captured context

```json
{
  "context": {
    "current_room": "12403",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12403"
  },
  "created_at": "2026-11-14T18:51:18Z",
  "description": "this and western rooms are an instance, instance should be placed exactly in the middle between norther and southern rooms, As special icon, of sort",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fcdce82ad24f7128dfe4ddb353e780ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          274,
          -161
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
          274,
          -161,
          0.290315061807632
        ]
      },
      "key": "mume:4187723",
      "map_id": "12403",
      "mmapper_cell": [
        274,
        -161,
        0
      ],
      "name": "Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:51:24.176Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Ruins 12403 and the Ash-filled Courtyard 12404 are one hand instance space:ruins-under-the-bluff, its mark (a ruined village, Ruined_Village_Mannish model, 0.7 a side) on the line between Heath-covered Land 12216 and Brush 12193 (274,-168.5), both ways into the one mark. Spec tools/place_by_hand/hand_20261119_bluff_ruins.json. Undo: drop the space entry, apply again. Visual acceptance: pending.
