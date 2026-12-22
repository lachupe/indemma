---
id: "MAPEDIT.445"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "02f1beaf281be59f2b9ca3fffdb454d4"
requested_at: "2026-11-07T01:53:39Z"
closed: "2026-11-14"
---

# MAPEDIT.445 — this is an instance and the room 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "99341",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99341"
  },
  "created_at": "2026-11-07T01:53:39Z",
  "description": "this is an instance and the room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "02f1beaf281be59f2b9ca3fffdb454d4",
  "rooms": [
    {
      "authored": {
        "centre": [
          273,
          -170
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          273,
          -170,
          -0.436521768569946
        ]
      },
      "key": "mume:4342177",
      "map_id": "99341",
      "mmapper_cell": [
        273,
        -170,
        -1
      ],
      "name": "Mouth of a Culvert"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:53:44.942Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the culvert (99341, 99342) an instance, entered on the river coast hillside south of 12141. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
