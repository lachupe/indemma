---
id: "MAPEDIT.990"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "818b1190bb1efe26b846412aec60aaad"
requested_at: "2026-11-18T21:43:38Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.990 — previously it was possible to actually go 1N from the southern room and actually stand on the ledge.

## Request and captured context

```json
{
  "context": {
    "current_room": "38005",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "38005"
  },
  "created_at": "2026-11-18T21:43:38Z",
  "description": "previously it was possible to actually go 1N from the southern room and actually stand on the ledge. Albeit the ledge was probably too big, but it was great. the ledge has exits E W which are covered right now",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "818b1190bb1efe26b846412aec60aaad",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -158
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
          377,
          -158,
          41.3586959838867
        ]
      },
      "key": "mume:1829749",
      "map_id": "38005",
      "mmapper_cell": [
        105,
        -240,
        0
      ],
      "name": "Upon the Peak of Zirakzigil"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:43:43.503Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: "Above the Clouds" north of the peak, the ledge, and its ways east and west need a picture of today's drawing; no hand change since 11-05 names it (the peak's height HS.716 is 11-22, after this request), so what covers the ledge is not found yet.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 38005 floor 190 flat, N/E/W open, no wall pieces; snow cover and south neighbour's tower model could overhang Owed: a picture after the next bake (MAPEDIT_990:38008:orbit:0:0.4:60, eyes from 38005 at 90 and 270).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
