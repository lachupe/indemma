---
id: "MAPEDIT.312"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d64443d9cd319ebb72b903c0f9bdbb22"
requested_at: "2026-10-31T23:53:05Z"
closed: "2026-12-12"
---

# MAPEDIT.312 — it says waterfall, but where?

## Request and captured context

```json
{
  "context": {
    "current_room": "17396",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17396"
  },
  "created_at": "2026-10-31T23:53:05Z",
  "description": "it says waterfall, but where?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d64443d9cd319ebb72b903c0f9bdbb22",
  "rooms": [
    {
      "authored": {
        "centre": [
          188.0,
          -125.0
        ],
        "frame": "space:the-cave-by-the-spring",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-forest",
        "position": [
          188.0,
          -125.0,
          0.0
        ]
      },
      "key": "mume:1534118",
      "map_id": "17396",
      "mmapper_cell": [
        188,
        -125,
        0
      ],
      "name": "The Waterfall"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-11-01

Not geometry: routed to the water track (the waterfall the words name). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: water track/FEAT.137.

See also (ticket cleanup 2026-12-01): MAPEDIT.517 (waterfall is missing; at shots). Same room, related ask: the verifier judges them together.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
