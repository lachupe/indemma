---
id: "MAPEDIT.398"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "252f32ed6620ca834a50232627cffa1d"
requested_at: "2026-11-07T01:05:43Z"
closed: "2026-11-15"
---

# MAPEDIT.398 — this 4 rooms should be a miniature in the 2 available rooms where they would be placed in the world

## Request and captured context

```json
{
  "context": {
    "current_room": "99313",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99313"
  },
  "created_at": "2026-11-07T01:05:43Z",
  "description": "this 4 rooms should be a miniature in the 2 available rooms where they would be placed in the world",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "252f32ed6620ca834a50232627cffa1d",
  "rooms": [
    {
      "authored": {
        "centre": [
          252,
          -161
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
          252,
          -161,
          0.620966374874115
        ]
      },
      "key": "mume:4644741",
      "map_id": "99313",
      "mmapper_cell": [
        252,
        -161,
        0
      ],
      "name": "On an Overgrown Pathway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:14:23.896Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the four cottage rooms are one miniature over the two free cells (250,-167), (251,-167); arrow proposal A016 is moot. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
