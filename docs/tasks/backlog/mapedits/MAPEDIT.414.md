---
id: "MAPEDIT.414"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a302b8a5e6c614c0ed3bcbbc60733bc2"
requested_at: "2026-11-07T01:17:44Z"
closed: "2026-11-15"
---

# MAPEDIT.414 — an instance and rooms below

## Request and captured context

```json
{
  "context": {
    "current_room": "11795",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11795"
  },
  "created_at": "2026-11-07T01:17:44Z",
  "description": "an instance and rooms below",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a302b8a5e6c614c0ed3bcbbc60733bc2",
  "rooms": [
    {
      "authored": {
        "centre": [
          242,
          -178
        ],
        "frame": "space:ruined-crypt",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ruined-crypt",
        "position": [
          242,
          -178,
          0
        ]
      },
      "key": "mume:2130173",
      "map_id": "11795",
      "mmapper_cell": [
        242,
        -178,
        0
      ],
      "name": "Ruined Crypt"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:38:40.994Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Ruined Crypt an instance with the Cramped Cave Passage and Damp Cave below (11798/11799 are in the River Bottom instance). Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
