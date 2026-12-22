---
id: "MAPEDIT.759"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7983f90fa3587dfc23fd1bdca6200d9f"
requested_at: "2026-11-14T18:13:08Z"
closed: "2026-11-20"
---

# MAPEDIT.759 — ladder up in this room, room 1w, room 2w are all too tall, they like stand in the air

## Request and captured context

```json
{
  "context": {
    "current_room": "13538",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13538"
  },
  "created_at": "2026-11-14T18:13:08Z",
  "description": "ladder up in this room, room 1w, room 2w are all too tall, they like stand in the air",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7983f90fa3587dfc23fd1bdca6200d9f",
  "rooms": [
    {
      "authored": {
        "centre": [
          332,
          -193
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
          332,
          -193,
          2.90845799446106
        ]
      },
      "key": "mume:12341836",
      "map_id": "13538",
      "mmapper_cell": [
        332,
        -193,
        0
      ],
      "name": "Forest Border"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:13:21.584Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read: the three Forest Border rooms 13538, 13539, 13540 each have a way up (CLIMB, FALL) to a deathtrap cleft (119696, 119695, 120220, omitted rooms); their floors (13.4, 12.9, 12.8) sit level with the forest north (12.8-13.4), so the "ladder up" in each is what stands in the air, the way up drawn to a room that is not drawn. Left 2026-11-19: needs code: the way up to an omitted deathtrap (a warning, decisions page) drawn as a short climb against the mountain foot, not a full ladder into the air; FEAT.272 (ways up and down drawn as real things) owns it. No hand edit. Visual acceptance: pending.
