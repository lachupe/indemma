---
id: "MAPEDIT.340"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5385f346200f6e6936f96e8f1e1ad259"
requested_at: "2026-11-07T00:14:53Z"
closed: "2026-11-15"
---

# MAPEDIT.340 — at least up to this room, everything is an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "99010",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99010"
  },
  "created_at": "2026-11-07T00:14:53Z",
  "description": "at least up to this room, everything is an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5385f346200f6e6936f96e8f1e1ad259",
  "rooms": [
    {
      "authored": {
        "centre": [
          190,
          -140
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
          190,
          -140,
          1.11880099773407
        ]
      },
      "key": "mume:7424440",
      "map_id": "99010",
      "mmapper_cell": [
        190,
        -140,
        0
      ],
      "name": "The Underground Beach"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:14:58.318Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Noble Rooms, White Room, Sacrificial Hall, Wightlord's Chamber, Treasure Chambers and the Underground Beach 99010 in the instance (deepest storey, north of them the Catacombs' pillar halls). Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
