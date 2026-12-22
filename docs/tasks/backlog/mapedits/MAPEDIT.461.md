---
id: "MAPEDIT.461"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e4889a021319dbf51af4862295cd4c6f"
requested_at: "2026-11-07T01:19:12Z"
closed: "2026-11-28"
---

# MAPEDIT.461 — instance with two entrances

## Request and captured context

```json
{
  "context": {
    "current_room": "11793",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11793"
  },
  "created_at": "2026-11-07T01:19:12Z",
  "description": "instance with two entrances",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e4889a021319dbf51af4862295cd4c6f",
  "rooms": [
    {
      "authored": {
        "centre": [
          246.0,
          -185.0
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
          246.0,
          -185.0,
          0.650475561618805
        ]
      },
      "key": "mume:2256101",
      "map_id": "11793",
      "mmapper_cell": [
        246,
        -185,
        0
      ],
      "name": "Small Cottage"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): Small Cottage (11793) a one-room instance (space:map:11793) entered south from A Fine Lawn (11792); its east door to A Trail in the Plains (11473) is its second way in. Undo: drop the space in hand_20261107_greyflood.json. Visual acceptance: pending.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> two rooms, room 11792 should also be in the instance

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): A Fine Lawn 11792 is a room of the cottage instance with the Small Cottage 11793; the instance is entered east from Brushy Grassland 11794 (the lawn's way west) and west from A Trail in the Plains 11473 (the cottage's hidden east door, drawn as a house) (tools/place_by_hand/hand_20261107_greyflood.json, space:map:11793). Undo: take 11792 out of the space, put the front back to map:11792 south and drop the 11473 portal. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Yes, but it should be one instance, one icon with two entrances, not two separate ones

Capture rooms: 11793
