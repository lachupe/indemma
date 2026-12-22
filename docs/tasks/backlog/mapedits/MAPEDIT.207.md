---
id: "MAPEDIT.207"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5e81ad5cd17d93136f1b787e9ab650cb"
requested_at: "2026-10-31T12:57:14Z"
closed: "2026-12-14"
---

# MAPEDIT.207 — Make this an instance with the outpost sign AND with the look over the valley below. i.e. place the 

## Request and captured context

```json
{
  "context": {
    "current_room": "111021",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111021"
  },
  "created_at": "2026-10-31T12:57:14Z",
  "description": "Make this an instance with the outpost sign AND with the look over the valley below. i.e. place the room W W N U to overlook the valley",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5e81ad5cd17d93136f1b787e9ab650cb",
  "rooms": [
    {
      "authored": {
        "centre": [
          56.0,
          -56.0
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
          56.0,
          -56.0,
          0.59442937374115
        ]
      },
      "key": "fp:6b4c23e55a02",
      "map_id": "111021",
      "mmapper_cell": [
        56,
        -56,
        0
      ],
      "name": "Ridge Overlooking the River"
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

## Batch 2026-10-31

Needs a decision: "place the room W W N U" does not match 111021's exits (west to Forest Byway 97495, whose north is Foresty Darkness 111023, up from it the Tree-top Outpost 111024). Asked the user, 2026-10-31.

## Coordinator's decision 2026-12-12

The user handed the call to the coordinator ("YOU DECIDE", 2026-12-12). Reading of "place the room W W N U to overlook the valley": from 111021 the way west, north and up leads to the Tree-top Outpost 111024 (via 97495 and 111023); the outpost is the lookout. Decision: 111021 keeps its place and carries the outpost sign; 111024 is placed and raised so that its platform looks out over the valley below (the open side toward the valley, no wall or canopy blocking that view). No new instance or local space is made. Next: the map-edits batch places 111024 by hand spec and checks the view from it.

## Closed 2026-12-12

The user confirmed 111024 (Tree-top Outpost) is the lookout over the valley; 111021 keeps the outpost sign. Closed by the user.
