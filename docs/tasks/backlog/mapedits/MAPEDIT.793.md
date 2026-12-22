---
id: "MAPEDIT.793"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2bb67d4753be7b747bb1ee264a9363df"
requested_at: "2026-11-14T23:58:31Z"
closed: "2026-11-17"
---

# MAPEDIT.793 — hut to the west is too far west, it got to be right there with the door

## Request and captured context

```json
{
  "context": {
    "current_room": "8344",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8344"
  },
  "created_at": "2026-11-14T23:58:31Z",
  "description": "hut to the west is too far west, it got to be right there with the door",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2bb67d4753be7b747bb1ee264a9363df",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -56.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.2370920181274
        ]
      },
      "key": "mume:11187317",
      "map_id": "8344",
      "mmapper_cell": [
        462,
        -59,
        0
      ],
      "name": "End of the Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:58:36.463Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The hut's way in stands against the west side of End of the Path 8344 (middle 461.19,-56.75, 0.625 across), not a cell away.
Batch: tools/place_by_hand/hand_20261115_hut_path.json (spec hand-20261115-hut-path); undo: put back at [461.0, -57.0] in the portal of space:inside-the-hut. Visual acceptance: pending.
