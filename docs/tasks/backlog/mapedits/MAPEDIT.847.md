---
id: "MAPEDIT.847"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4135b65c17f0dbda6afa87175a09728d"
requested_at: "2026-11-15T20:29:50Z"
closed: "2026-11-18"
---

# MAPEDIT.847 — L bridge is required here

## Request and captured context

```json
{
  "context": {
    "current_room": "21954",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21954"
  },
  "created_at": "2026-11-15T20:29:50Z",
  "description": "L bridge is required here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4135b65c17f0dbda6afa87175a09728d",
  "rooms": [
    {
      "authored": {
        "centre": [
          421,
          -147
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          421,
          -147,
          0
        ]
      },
      "key": "mume:9580728",
      "map_id": "21954",
      "mmapper_cell": [
        421,
        -147,
        0
      ],
      "name": "Arched Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T20:29:55.613Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: data/overlays/readings.json mume:9580728 `bridge@east` -> `bridge` (a named side forces a straight deck; with none, PropSlots.turn_slot() turns the deck east to the gates and south to the road), note says why; data/props/bridges.json `today` the same. Doubtful: the south way is Lorien's front (a frame crossing); if the deck stays straight in the picture, turn_slot must count the instance's way in as open (code). An L deck is level (BridgeArch), so the high arch goes. Undo: put bridge@east back.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
