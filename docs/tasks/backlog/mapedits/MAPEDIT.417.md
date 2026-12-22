---
id: "MAPEDIT.417"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8c20a8ec3bcfd5c3c5c815fccadb5da9"
requested_at: "2026-11-07T01:23:14Z"
closed: "2026-11-15"
---

# MAPEDIT.417 — remove the old shacks spread around in the city, north is a house, normal, may be even specially ren

## Request and captured context

```json
{
  "context": {
    "current_room": "11509",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11509"
  },
  "created_at": "2026-11-07T01:23:14Z",
  "description": "remove the old shacks spread around in the city, north is a house, normal, may be even specially rendered model - its chiefs house. Either way, it must take two rooms and the walls should be part of the model.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8c20a8ec3bcfd5c3c5c815fccadb5da9",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -197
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
          211,
          -197,
          0
        ]
      },
      "key": "mume:3153083",
      "map_id": "11509",
      "mmapper_cell": [
        211,
        -197,
        0
      ],
      "name": "Master Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:29:23.504Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): already one house in tharbad.json (the Inner Yard instance north of Master Road); 419 makes it one cell, which it is (now at 211,-195). Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
