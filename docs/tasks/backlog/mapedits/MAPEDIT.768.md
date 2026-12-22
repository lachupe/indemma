---
id: "MAPEDIT.768"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "25433a4bb2cda8d2da3c95a18c349085"
requested_at: "2026-11-14T18:37:13Z"
closed: "2026-11-20"
---

# MAPEDIT.768 — add 12340 to this instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12339",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12339"
  },
  "created_at": "2026-11-14T18:37:13Z",
  "description": "add 12340 to this instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "25433a4bb2cda8d2da3c95a18c349085",
  "rooms": [
    {
      "authored": {
        "centre": [
          284,
          -168
        ],
        "frame": "space:hidden-village",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hidden-village",
        "position": [
          284,
          -168,
          -1
        ]
      },
      "key": "mume:5702096",
      "map_id": "12339",
      "mmapper_cell": [
        284,
        -168,
        0
      ],
      "name": "Flooded Underground Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:37:18.959Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): tools/place_by_hand/hand_20261110_eregion_village.json: the Underground Sluice 12340 joins space:hidden-village, east of the Flooded Underground Chamber 12339 on its storey. Held back on 2026-11-10 for FIX.442 (vacated cells left as hollows); the user's newer word takes it in: if the bake leaves a hollow at (285,-168), that is FIX.442. Undo: drop map:12340 from the space's rooms and its line, apply again. Visual acceptance: pending.
