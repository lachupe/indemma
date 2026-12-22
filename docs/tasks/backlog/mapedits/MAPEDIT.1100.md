---
id: "MAPEDIT.1100"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "636ba6bb3658d24b398924d959ad7a7e"
requested_at: "2026-11-19T23:43:39Z"
closed: "2026-12-21"
---

# MAPEDIT.1100 — place this room, where it belongs, 1D of the bridge above. and the rest to the west into an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "8552",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8552"
  },
  "created_at": "2026-11-19T23:43:39Z",
  "description": "place this room, where it belongs, 1D of the bridge above. and the rest to the west into an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "636ba6bb3658d24b398924d959ad7a7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          458,
          -38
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
          458,
          -38,
          21.7527179718018
        ]
      },
      "key": "mume:7370051",
      "map_id": "8552",
      "mmapper_cell": [
        458,
        -38,
        0
      ],
      "name": "Mountain River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:43:44.784Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): superseded: the user's later MAPEDIT.322 decision (11-20) rejected the stream miniature (stream stays in the world as a gorge); not simple. Not staged.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open. (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: Your MAPEDIT.322 decision (11-20) keeps the Mountain River as a gorge in the world; should 8552 still go one storey under the bridge with the river rooms west of it made an instance, which undoes that decision here?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Works, close the ticket
