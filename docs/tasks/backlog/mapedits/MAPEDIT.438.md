---
id: "MAPEDIT.438"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bcbfcef3d2dff78d941ac2d738179be7"
requested_at: "2026-11-07T01:49:14Z"
closed: "2026-11-15"
---

# MAPEDIT.438 — this is the beginning of tharbad sewers, this room and all rooms below up to a few exits should be p

## Request and captured context

```json
{
  "context": {
    "current_room": "93651",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93651"
  },
  "created_at": "2026-11-07T01:49:14Z",
  "description": "this is the beginning of tharbad sewers, this room and all rooms below up to a few exits should be part of the sewers",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bcbfcef3d2dff78d941ac2d738179be7",
  "rooms": [
    {
      "authored": {
        "centre": [
          234,
          -182
        ],
        "frame": "space:inside-a-small-stone-building",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214,
          -185,
          0
        ]
      },
      "key": "mume:7600984",
      "map_id": "93651",
      "mmapper_cell": [
        234,
        -182,
        0
      ],
      "name": "Inside a Small Stone Building"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:49:58.798Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): the stone building 93651 and its cellar 93650 join the dungeons' space with a way in east from 11214 (no model yet). Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
