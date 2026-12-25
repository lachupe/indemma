---
id: "MAPEDIT.259"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "44401d61d4656aadca96d87a1a3115cd"
requested_at: "2026-10-31T23:08:29Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.259 — west appears to be walkable, but its not

## Request and captured context

```json
{
  "context": {
    "current_room": "110563",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110563"
  },
  "created_at": "2026-10-31T23:08:29Z",
  "description": "west appears to be walkable, but its not",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "44401d61d4656aadca96d87a1a3115cd",
  "rooms": [
    {
      "authored": {
        "centre": [
          51.0,
          -88.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          51.0,
          -88.0,
          0.116975203156471
        ]
      },
      "key": "fp:b124ee8f12be",
      "map_id": "110563",
      "mmapper_cell": [
        51,
        -88,
        0
      ],
      "name": "Sandy Beach"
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

Not geometry: routed to the closed west side reads as walkable: a side look question (boundaries), left for the user's review. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: sides.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: a closed side that looks walkable, block B4 (open-looking closed sides).

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1375 (Sand stays above the sea past the open side of a beach), and this ticket waits for it.

## Outcome 2026-12-24: met

Its cause was FIX.1375, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
