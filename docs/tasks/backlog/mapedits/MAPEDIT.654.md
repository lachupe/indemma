---
id: "MAPEDIT.654"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "40f4801da462a0fb5c1448590fb7e86b"
requested_at: "2026-11-13T20:44:24Z"
closed: "2026-11-14"
---

# MAPEDIT.654 — WARGS are content of the room, dynamic content. They are not missing

## Request and captured context

```json
{
  "context": {
    "current_room": "3479",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3479"
  },
  "created_at": "2026-11-13T20:44:24Z",
  "description": "WARGS are content of the room, dynamic content. They are not missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "40f4801da462a0fb5c1448590fb7e86b",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -67.0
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
          233.0,
          -67.0,
          0.983780562877655
        ]
      },
      "key": "mume:8389799",
      "map_id": "3479",
      "mmapper_cell": [
        233,
        -67,
        0
      ],
      "name": "A Dusty Path"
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

## Outcome 2026-11-14 (FIX.498, branch fix/498-mobs-not-missing)

Fixed as a class: a reading's prop row that is a mob (named by the reading's own life rows, or quoting a mob's room line in
data/mobs/mobs.json) is the mob layer's, never Missing. 3479's grey wolf and ferocious warg are no longer on the card; map-wide
778 mob rows left the Missing line (0 remain). Visual acceptance: the user's.
