---
id: "MAPEDIT.442"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "391fb8dbbc876b990410c883612c015e"
requested_at: "2026-11-07T01:51:59Z"
closed: "2026-11-15"
---

# MAPEDIT.442 — again, exit is already to the east, but it is too far east

## Request and captured context

```json
{
  "context": {
    "current_room": "12504",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12504"
  },
  "created_at": "2026-11-07T01:51:59Z",
  "description": "again, exit is already to the east, but it is too far east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "391fb8dbbc876b990410c883612c015e",
  "rooms": [
    {
      "authored": {
        "centre": [
          270,
          -179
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
          270,
          -179,
          1.77309787273407
        ]
      },
      "key": "mume:603054",
      "map_id": "12504",
      "mmapper_cell": [
        270,
        -179,
        0
      ],
      "name": "Cliffs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:52:04.415Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the cave mouth stands inside Cliffs 12504 against its east side. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
