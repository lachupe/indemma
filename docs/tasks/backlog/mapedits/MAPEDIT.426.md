---
id: "MAPEDIT.426"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bf9937cf35b455bed152d0456cf774bc"
requested_at: "2026-11-07T01:36:08Z"
closed: "2026-11-15"
---

# MAPEDIT.426 — this room should for sure already be part of the sewers, so this and all doors below belog to the th

## Request and captured context

```json
{
  "context": {
    "current_room": "116474",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116474"
  },
  "created_at": "2026-11-07T01:36:08Z",
  "description": "this room should for sure already be part of the sewers, so this and all doors below belog to the tharbad sewers, which is sort of different zone",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bf9937cf35b455bed152d0456cf774bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -190
        ],
        "frame": "space:entrance-of-the-thirsty-ranger-s-inn",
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
          -190,
          0
        ]
      },
      "key": "mume:1810617",
      "map_id": "116474",
      "mmapper_cell": [
        214,
        -190,
        0
      ],
      "name": "The Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:51:22.146Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): the staircase 116474 and cellar 116475 join the dungeons' space (the sewers), entered north of the inn; a separate sewer zone does not exist yet. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
