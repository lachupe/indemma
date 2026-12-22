---
id: "MAPEDIT.282"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b0ec5ba148426503c3387da0e5f3a25b"
requested_at: "2026-10-31T23:29:04Z"
closed: "2026-11-15"
---

# MAPEDIT.282 — sounds like this is a much higher hill then it is right now

## Request and captured context

```json
{
  "context": {
    "current_room": "2162",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2162"
  },
  "created_at": "2026-10-31T23:29:04Z",
  "description": "sounds like this is a much higher hill then it is right now",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b0ec5ba148426503c3387da0e5f3a25b",
  "rooms": [
    {
      "authored": {
        "centre": [
          129.0,
          -88.0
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
          129.0,
          -88.0,
          1.72978937625885
        ]
      },
      "key": "mume:4130566",
      "map_id": "2162",
      "mmapper_cell": [
        129,
        -88,
        0
      ],
      "name": "The King Hill"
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

Height, not layout: heights_hand.json HS.109, kind above, The King Hill 2162 over Chalk Hills Trail 2161 (its one neighbour by exit) by at least 6, storey false. Needs a bake (tools/world_bake.py) to show; no layout change.

Undo: drop HS.109 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

Follow-up (the user, 2026-11-01): the building one cell east of The King Hill, Ranger Outpost 2163 (an indoor room, one room), drew as a broken house (oversized roof over wall pieces that do not close). Now an instance: space:ranger-outpost (house family, icon house) in tools/place_by_hand/hand_20261101_ranger_outpost.json, front Ranger's Hill 2164 north; the world keeps the entrance with a normal-sized house. Its way down into the Temple Ruins instance is unchanged. geo: 2163 is in space:ranger-outpost, south to 2164 and down both jump 0. Undo: drop the line (spec hand-20261101-ranger-outpost). Visual acceptance: pending the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
