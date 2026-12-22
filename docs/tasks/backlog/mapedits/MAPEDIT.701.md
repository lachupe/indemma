---
id: "MAPEDIT.701"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea1843a84c11a2f0b25246667b1c89fa"
requested_at: "2026-11-13T21:40:46Z"
closed: "2026-11-14"
---

# MAPEDIT.701 — this two room may then be totally normal

## Request and captured context

```json
{
  "context": {
    "current_room": "5438",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5438"
  },
  "created_at": "2026-11-13T21:40:46Z",
  "description": "this two room may then be totally normal",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea1843a84c11a2f0b25246667b1c89fa",
  "rooms": [
    {
      "authored": {
        "centre": [
          292.0,
          -85.0
        ],
        "frame": "space:an-important-looking-house",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          294.0,
          -81.0,
          0.223760187625885
        ]
      },
      "key": "mume:6105117",
      "map_id": "5438",
      "mmapper_cell": [
        292,
        -85,
        0
      ],
      "name": "An Important Looking House"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

An Important Looking House 5438 and The Village Chief's Office 5439 are plain rooms of the stoor village's instance:
the rules' house space `space:an-important-looking-house` is rejected by hand, spec tools/place_by_hand/hand_20261114_hollow_ridge.json.
Undo: drop the rejection and take the two rooms out of `space:the-stoor-village`. Visual acceptance: pending.
