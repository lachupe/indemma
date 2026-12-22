---
id: "MAPEDIT.520"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "64572a5679364d9147c1a9537e5d2d08"
requested_at: "2026-11-07T17:51:26Z"
closed: "2026-11-14"
---

# MAPEDIT.520 — the buildings to the east is the village, we have it. remove the cottages

## Request and captured context

```json
{
  "context": {
    "current_room": "120504",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120504"
  },
  "created_at": "2026-11-07T17:51:26Z",
  "description": "the buildings to the east is the village, we have it. remove the cottages",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "64572a5679364d9147c1a9537e5d2d08",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -106.0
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
          213.0,
          -106.0,
          3.03583550453186
        ]
      },
      "key": "mume:2716930",
      "map_id": "120504",
      "mmapper_cell": [
        213,
        -106,
        0
      ],
      "name": "Greenway"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A follow-up 2026-11-07, the two frontage cottages east of Greenway 120504 (reading "some decrepit buildings") are suppressed in the room (suppress house). Undo: drop the room line. Spec tools/place_by_hand/hand_20261107_greenway.json. Visual acceptance: pending the user's look.
