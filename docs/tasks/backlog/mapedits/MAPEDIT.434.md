---
id: "MAPEDIT.434"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a465ba6798c649fd98ebc7f6ee9c7c6"
requested_at: "2026-11-07T01:44:22Z"
closed: "2026-11-15"
---

# MAPEDIT.434 — ok, all this "upper" rooms should be placed where they belong, just one above the other, as they bel

## Request and captured context

```json
{
  "context": {
    "current_room": "11579",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11579"
  },
  "created_at": "2026-11-07T01:44:22Z",
  "description": "ok, all this \"upper\" rooms should be placed where they belong, just one above the other, as they belong to the city",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a465ba6798c649fd98ebc7f6ee9c7c6",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -185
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
          215,
          -185,
          0.54347825050354
        ]
      },
      "key": "mume:3638762",
      "map_id": "11579",
      "mmapper_cell": [
        215,
        -185,
        0
      ],
      "name": "On the Rooftop"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:45:51.324Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: rooftops two storeys over the city's north end. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
