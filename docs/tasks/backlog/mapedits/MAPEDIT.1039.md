---
id: "MAPEDIT.1039"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2e5898d75ab619a237b86b6f58408de1"
requested_at: "2026-11-19T00:04:15Z"
closed: "2026-11-20"
---

# MAPEDIT.1039 — this room may probably be drawn south of 104535, or E S of it. Make this room part of the world and 

## Request and captured context

```json
{
  "context": {
    "current_room": "104829",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104829"
  },
  "created_at": "2026-11-19T00:04:15Z",
  "description": "this room may probably be drawn south of 104535, or E S of it. Make this room part of the world and room D, and DE an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2e5898d75ab619a237b86b6f58408de1",
  "rooms": [
    {
      "authored": {
        "centre": [
          492,
          -86
        ],
        "frame": "space:dark-cave-3",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:dark-cave-3",
        "position": [
          492,
          -86,
          1
        ]
      },
      "key": "mume:7975953",
      "map_id": "104829",
      "mmapper_cell": [
        492,
        -87,
        0
      ],
      "name": "An Untouched Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:04:20.410Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: An Untouched Garden 104829 a room of the world at its cell south of A High Hill 104535; Underground Cave 104828 and Dark Cave 104827 an instance below it (the rules' dark-cave-3 rejected). Undo: drop the lines. Visual acceptance: pending.
