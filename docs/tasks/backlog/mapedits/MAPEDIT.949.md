---
id: "MAPEDIT.949"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0ede06d3dc90ee85be8919f48ab873a5"
requested_at: "2026-11-17T20:34:58Z"
closed: "2026-11-20"
---

# MAPEDIT.949 — actually a followup ticket to the previous. Add this compound to the same instance. Even though they

## Request and captured context

```json
{
  "context": {
    "current_room": "121626",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121626"
  },
  "created_at": "2026-11-17T20:34:58Z",
  "description": "actually a followup ticket to the previous. Add this compound to the same instance. Even though they are not quite connected, they ar ethe same and located in the same room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0ede06d3dc90ee85be8919f48ab873a5",
  "rooms": [
    {
      "authored": {
        "centre": [
          224,
          -90
        ],
        "frame": "space:large-farmhouse",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:large-farmhouse",
        "position": [
          224,
          -90,
          0
        ]
      },
      "key": "mume:9663280",
      "map_id": "121626",
      "mmapper_cell": [
        224,
        -90,
        0
      ],
      "name": "Farmhands' Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:35:06.321Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the Farmhands' Quarters 121626 stays in the same farm instance (space:large-farmhouse, with the farmhouse, kitchen, loft, the Large Farm and the barn); its door east from Rocky Slope 110312 goes into the same farmstead mark at (220,-89), drawn once (look none), not a second icon. Spec tools/place_by_hand/hand_20261119_large_farm.json. Undo: drop the `map:110312 east` portal, apply again. Visual acceptance: pending.
