---
id: "MAPEDIT.984"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dc7da779b152db2d0528a26d7e1d7341"
requested_at: "2026-11-18T21:35:56Z"
closed: "2026-11-20"
---

# MAPEDIT.984 — remove this houses. the description states there are some structures outside of the room, entrance b

## Request and captured context

```json
{
  "context": {
    "current_room": "37230",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "37230"
  },
  "created_at": "2026-11-18T21:35:56Z",
  "description": "remove this houses. the description states there are some structures outside of the room, entrance blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dc7da779b152db2d0528a26d7e1d7341",
  "rooms": [
    {
      "authored": {
        "centre": [
          122,
          -206
        ],
        "frame": "space:moria",
        "size": [
          1,
          1
        ],
        "storey": 14
      },
      "display": {
        "frame": "space:moria",
        "position": [
          122,
          -206,
          14.5
        ]
      },
      "key": "mume:7444171",
      "map_id": "37230",
      "mmapper_cell": [
        120,
        -156,
        0
      ],
      "name": "Azaghal's Way"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:36:01.473Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/readings.json hand entry mume:7444171 (Azaghal's Way 37230) `suppress: ["house"]`, as MAPEDIT.565: the two stone houses on its north side came from the reading's row built.structures "bordered to both sides by large structures"; in Moria these are the hewn halls whose entrances are "blocked or totally destroyed", the road's own rock walls, not free-standing houses. The only Moria room with a frontage house. The props layer (props.json.gz) is rebuilt by the landing package's props bake (land_package.sh 5b); until then tests.test_props_layer_fresh is red on this branch by design. Undo: drop the entry. Visual acceptance: pending.
