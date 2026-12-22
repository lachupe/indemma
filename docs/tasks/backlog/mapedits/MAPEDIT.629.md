---
id: "MAPEDIT.629"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1d244b5ac2e49e78c648634ba66d838f"
requested_at: "2026-11-13T19:53:34Z"
closed: "2026-11-14"
---

# MAPEDIT.629 — this and north should be one instance

## Request and captured context

```json
{
  "context": {
    "current_room": "117254",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117254"
  },
  "created_at": "2026-11-13T19:53:34Z",
  "description": "this and north should be one instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1d244b5ac2e49e78c648634ba66d838f",
  "rooms": [
    {
      "authored": {
        "centre": [
          224.0,
          -48.0
        ],
        "frame": "space:seedy-hideout",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:seedy-hideout",
        "position": [
          224.0,
          -48.0,
          0.0
        ]
      },
      "key": "mume:11828101",
      "map_id": "117254",
      "mmapper_cell": [
        224,
        -48,
        0
      ],
      "name": "Barren Pasture"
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

The Barren Pasture 117254 and the Goatherder's House 117253 north of it are one place in the hideout's instance: the house stands straight north of the pasture (224,-47 of the instance's frame, was six cells west at 218,-48), where the pasture's words put it, so the house's south door meets the pasture; both were already rooms of the one instance (space:seedy-hideout), drawn apart. Read as: the house and this room together, one piece; if the user meant fewer rooms in the instance, it is a question. Undo: drop the 117253 line from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.
