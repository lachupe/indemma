---
id: "MAPEDIT.1085"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "59687475551bd42d8c4c615b3101a712"
requested_at: "2026-11-19T01:19:59Z"
closed: "2026-11-20"
---

# MAPEDIT.1085 — this room may be place next to eastern room

## Request and captured context

```json
{
  "context": {
    "current_room": "111455",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111455"
  },
  "created_at": "2026-11-19T01:19:59Z",
  "description": "this room may be place next to eastern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "59687475551bd42d8c4c615b3101a712",
  "rooms": [
    {
      "authored": {
        "centre": [
          585,
          -64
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
          585,
          -64,
          3.09697699546814
        ]
      },
      "key": "mume:3651788",
      "map_id": "111455",
      "mmapper_cell": [
        585,
        -64,
        0
      ],
      "name": "Looming Oaks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:20:04.328Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Looming Oaks 111455 is placed next to its eastern room Looming Oaks 111456, in the north half of the cell of its twin Looming Oaks 112341 (585,-70). With it its west room Entrance to a Broad Valley 111454 (a twin of 112237, with the same name and ways) goes into the north half of 112237's cell (584,-70), so 111454's ways west (Rugged Forest 111458) and east (111455) meet. 112237 and 112341 keep the south halves and their ways. Spec tools/place_by_hand/hand_20261119_emyn_nu_fuin.json. Undo: drop the four MAPEDIT.1085 lines. Visual acceptance: pending.
