---
id: "MAPEDIT.925"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f6c66596b88a0059716f8ca08b3f16a"
requested_at: "2026-11-17T14:24:38Z"
closed: "2026-11-20"
---

# MAPEDIT.925 — squeeze this room with 4733, storing them in this rooms place

## Request and captured context

```json
{
  "context": {
    "current_room": "17756",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17756"
  },
  "created_at": "2026-11-17T14:24:38Z",
  "description": "squeeze this room with 4733, storing them in this rooms place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1f6c66596b88a0059716f8ca08b3f16a",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -65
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
          247,
          -65,
          1.10903537273407
        ]
      },
      "key": "mume:13389178",
      "map_id": "17756",
      "mmapper_cell": [
        247,
        -65,
        0
      ],
      "name": "Pass through the Weather Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:24:44.035Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_weather_hills_tower.json: 925/926 Pass through the Weather Hills 17756 and At the Top of the Pass 17757 in the north halves of their cells, Grassy Hillside 4733 and At an Old Wall 4734 (up from them) in the south halves; 929 Hilltop Plateau 17761 (and 17762) moved up into the north half of their row, level with Before an Abandoned Tower 17760; 928 Hidden Trail 3505 (and 3506) take the south half above their own cells; 755 Cleft in the Weather Hills 17765 and A Ruined Wall 17764 take whole cells, Hilltop 4735 and Hilltop 5380 squeezed into the south halves. The six old lines of hand_20261101_east_road.json dropped there. Undo: drop the spec's lines and apply again (and restore the east-road lines from git). Visual acceptance: pending.
