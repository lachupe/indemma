---
id: "MAPEDIT.250"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22fefeb84e2dddf6b80b5c1468194d0d"
requested_at: "2026-10-31T22:59:19Z"
closed: "2026-12-12"
---

# MAPEDIT.250 — desc also says there is a portal in the western wall, leading to the corridor. We only have an archw

## Request and captured context

```json
{
  "context": {
    "current_room": "113342",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113342"
  },
  "created_at": "2026-10-31T22:59:19Z",
  "description": "desc also says there is a portal in the western wall, leading to the corridor. We only have an archway standing out there alone",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "22fefeb84e2dddf6b80b5c1468194d0d",
  "rooms": [
    {
      "authored": {
        "centre": [
          66.0,
          -99.0
        ],
        "frame": "space:corridor-by-massive-metal-doors",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:corridor-by-massive-metal-doors",
        "position": [
          66.0,
          -99.0,
          -3.0
        ]
      },
      "key": "mume:7491179",
      "map_id": "113342",
      "mmapper_cell": [
        67,
        -103,
        0
      ],
      "name": "Large Hall with Massive Pillars"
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

Not geometry: routed to FEAT.168 (a portal drawn in a wall). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.168.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
