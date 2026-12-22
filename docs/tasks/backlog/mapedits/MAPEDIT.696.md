---
id: "MAPEDIT.696"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e4d9f426faa2a8d94c06bd080bc62de1"
requested_at: "2026-11-13T21:35:06Z"
closed: "2026-12-12"
---

# MAPEDIT.696 — why is there an opening to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "5400",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5400"
  },
  "created_at": "2026-11-13T21:35:06Z",
  "description": "why is there an opening to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e4d9f426faa2a8d94c06bd080bc62de1",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -81.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          296.0,
          -83.0,
          0.2237608730793
        ]
      },
      "key": "mume:6832411",
      "map_id": "5400",
      "mmapper_cell": [
        296,
        -81,
        0
      ],
      "name": "Cave in the Hillside"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): not FIX.496's class. 5400 west's cave wall leaves a 2.2-unit gap for room 5426's way west to 5427: 5400 and 5426 are drawn on the same rectangle, so 5426's passage crosses 5400's closed west line (bake/side_kits.py leaves another room's way its gap). Moved to FIX.503; this stays open until that lands.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o696): the cave room's west wall stands with the twin room's way through it (FIX.503's class, moved there). Pictures: ../storage/tmp/walls/before1..3 (arch).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
