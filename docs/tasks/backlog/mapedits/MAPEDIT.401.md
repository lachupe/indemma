---
id: "MAPEDIT.401"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0b5564d61959aa98fc0770994c4e3374"
requested_at: "2026-11-07T01:07:23Z"
closed: "2026-11-15"
---

# MAPEDIT.401 — here as well, west is the city instance.

## Request and captured context

```json
{
  "context": {
    "current_room": "11846",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11846"
  },
  "created_at": "2026-11-07T01:07:23Z",
  "description": "here as well, west is the city instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0b5564d61959aa98fc0770994c4e3374",
  "rooms": [
    {
      "authored": {
        "centre": [
          249,
          -172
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
          249,
          -172,
          0.0764347836375237
        ]
      },
      "key": "mume:1593807",
      "map_id": "11846",
      "mmapper_cell": [
        249,
        -172,
        0
      ],
      "name": "On a River Drawing Close to Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:10:08.490Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): as 400. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
