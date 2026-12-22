---
id: "MAPEDIT.341"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f6138dcb484dcad71866d884570ad82d"
requested_at: "2026-11-07T00:15:47Z"
closed: "2026-11-15"
---

# MAPEDIT.341 — why is there a yellow arrow going east from this room? there is a normal connection

## Request and captured context

```json
{
  "context": {
    "current_room": "17846",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17846"
  },
  "created_at": "2026-11-07T00:15:47Z",
  "description": "why is there a yellow arrow going east from this room? there is a normal connection",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f6138dcb484dcad71866d884570ad82d",
  "rooms": [
    {
      "authored": {
        "centre": [
          191,
          -141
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
          191,
          -141,
          1.06657612323761
        ]
      },
      "key": "mume:5452509",
      "map_id": "17846",
      "mmapper_cell": [
        191,
        -141,
        0
      ],
      "name": "The Wightlord's Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:15:52.782Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): answered, no change: the east arrow is the second east exit (to the Treasure Chamber below, 123145), now in the instance under 17847. Check on the review page. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
