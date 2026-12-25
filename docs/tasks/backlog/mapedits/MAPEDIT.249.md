---
id: "MAPEDIT.249"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4ba88374a1ee929785d402edd187e2e5"
requested_at: "2026-10-31T22:58:38Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.249 — why are this wall with windows? This is underground isnt it? The room description says there are pil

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
  "created_at": "2026-10-31T22:58:38Z",
  "description": "why are this wall with windows? This is underground isnt it? The room description says there are pillars and many of them are broken.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4ba88374a1ee929785d402edd187e2e5",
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

Not geometry: routed to FEAT.176 (underground halls: no windows, pillars). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.176.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: underground halls without windows, with pillars, are FEAT.176.

## Status 2026-12-23

Checked in the baked data of today: it looks met. kit dwarven_ruined, sky underground; side pieces are dwarven wall/corner/ruined only, no window file; column and rubble props. tests/test_cave_owner_census.py (predicate only) Owed: a picture after the next bake (general rule FEAT.176 open).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
