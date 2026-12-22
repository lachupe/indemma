---
id: "MAPEDIT.431"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1b751403e2a22e4f413126755860fff7"
requested_at: "2026-11-07T01:40:44Z"
closed: "2026-11-15"
---

# MAPEDIT.431 — this room should sit in the city, exactly next to the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "11573",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11573"
  },
  "created_at": "2026-11-07T01:40:44Z",
  "description": "this room should sit in the city, exactly next to the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1b751403e2a22e4f413126755860fff7",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          222,
          -198,
          0.54347825050354
        ]
      },
      "key": "mume:7119690",
      "map_id": "11573",
      "mmapper_cell": [
        222,
        -198,
        0
      ],
      "name": "Back Alley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:40:49.418Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: 11573 at 217,-192 next to the bridge. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
