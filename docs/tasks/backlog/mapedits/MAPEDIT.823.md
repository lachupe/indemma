---
id: "MAPEDIT.823"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f7678b527dbd77ea4b4f5c90fe670d11"
requested_at: "2026-11-15T01:01:21Z"
closed: "2026-11-28"
---

# MAPEDIT.823 — door north is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "11558",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11558"
  },
  "created_at": "2026-11-15T01:01:21Z",
  "description": "door north is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f7678b527dbd77ea4b4f5c90fe670d11",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -192
        ],
        "frame": "space:the-entrance",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -192,
          1
        ]
      },
      "key": "mume:13947197",
      "map_id": "11558",
      "mmapper_cell": [
        210,
        -192,
        0
      ],
      "name": "Rest Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:01:26.889Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): no edit: the base capture of this batch (main) shows a stone archway door in 11558's north wall toward the Reception 11559 (a HIDDEN door in the game; the kit door shown); no hand line.
Capture rooms: 11558
