---
id: "MAPEDIT.1087"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "40854cc685dc2fa54a8ce9617b6727b6"
requested_at: "2026-11-19T01:22:53Z"
closed: "2026-11-20"
---

# MAPEDIT.1087 — part of the same instance to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "111942",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111942"
  },
  "created_at": "2026-11-19T01:22:53Z",
  "description": "part of the same instance to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "40854cc685dc2fa54a8ce9617b6727b6",
  "rooms": [
    {
      "authored": {
        "centre": [
          591,
          -58
        ],
        "frame": "space:dark-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dark-cave",
        "position": [
          591,
          -58,
          0
        ]
      },
      "key": "fp:574cb526a4c9",
      "map_id": "111942",
      "mmapper_cell": [
        591,
        -58,
        0
      ],
      "name": "Underground Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:22:58.578Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The dark cave under Dangerous Woods 111913 (space:dark-cave, 29 rooms, Underground Cavern 111942 and Black Granite Cavern 112316 with the caves west of it) is one instance; it was drawn as the rule's miniature at its shaft. Spec hand_20261119_emyn_nu_fuin.json. Undo: drop the dark-cave line. Visual acceptance: pending.
