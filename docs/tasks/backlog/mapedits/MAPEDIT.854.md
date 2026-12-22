---
id: "MAPEDIT.854"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1c5edc9be7b48e1f5d59e33faa1f3406"
requested_at: "2026-11-16T20:56:05Z"
closed: "2026-12-12"
---

# MAPEDIT.854 — this room draws roof at the room floor level, about 1m higher

## Request and captured context

```json
{
  "context": {
    "current_room": "8057",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8057"
  },
  "created_at": "2026-11-16T20:56:05Z",
  "description": "this room draws roof at the room floor level, about 1m higher",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1c5edc9be7b48e1f5d59e33faa1f3406",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -26
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          395,
          -26,
          -1
        ]
      },
      "key": "mume:12007643",
      "map_id": "8057",
      "mmapper_cell": [
        395,
        -12,
        0
      ],
      "name": "Dining Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T20:56:11.290Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Not fixed on mapedit/batch-854: the Dining Hall 8057 moved 4 cells west with the block (MAPEDIT.855), so its neighbours changed (the Graceful Archway 105212 west of it now); whether the roof still stands at its floor level must be seen after the landing (previews off, the user, 2026-11-17). If it does, it is a roof height (bake code), not a hand edit.

## Triage 2026-11-30

Verdict d (still open, never worked): Never fixed (outcome 2026-11-17: Dining Hall 8057 moved with the block, check after landing). Rivendell roofs were since rebuilt (4df4b2b36 FEAT.407 lids, 93c2a75b2 roof kit) but no picture shows 8057's roof height; unproven. Owner: other: Rivendell roofs (FEAT.407). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
