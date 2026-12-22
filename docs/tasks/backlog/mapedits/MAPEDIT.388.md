---
id: "MAPEDIT.388"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "694e736d92e52e165940ef044a9e82b1"
requested_at: "2026-11-07T00:56:59Z"
closed: "2026-11-15"
---

# MAPEDIT.388 — instance

## Request and captured context

```json
{
  "context": {
    "current_room": "11352",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11352"
  },
  "created_at": "2026-11-07T00:56:59Z",
  "description": "instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "694e736d92e52e165940ef044a9e82b1",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -157
        ],
        "frame": "space:alcove-of-smugglers",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:alcove-of-smugglers",
        "position": [
          218,
          -157,
          0
        ]
      },
      "key": "mume:4037096",
      "map_id": "11352",
      "mmapper_cell": [
        218,
        -157,
        0
      ],
      "name": "Alcove of Smugglers"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:57:04.990Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Alcove of Smugglers an instance. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
