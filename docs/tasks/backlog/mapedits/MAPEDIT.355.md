---
id: "MAPEDIT.355"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fd957dcba5fe7ef3a735488bbf7ea2af"
requested_at: "2026-11-07T00:32:44Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 98e0aacf867824a2 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.355 — i did not read the descriptions, but it seems like there is a HILL north, so N then it goes N W etc

## Request and captured context

```json
{
  "context": {
    "current_room": "120483",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120483"
  },
  "created_at": "2026-11-07T00:32:44Z",
  "description": "i did not read the descriptions, but it seems like there is a HILL north, so N then it goes N W etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fd957dcba5fe7ef3a735488bbf7ea2af",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -105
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
          211,
          -105,
          3.05876350402832
        ]
      },
      "key": "mume:3248311",
      "map_id": "120483",
      "mmapper_cell": [
        211,
        -105,
        0
      ],
      "name": "Before a Wide Fissure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:32:49.485Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.376.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.376 (open); stays open until that fix lands.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B7 (ground: rooms named as hills on flat land; FIX.376 is listed under B7 in docs/tasks/blocks/BLOCKS.md). A rule of the relief/planes solve, not a hand edit: left for the Caves session.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Audit 2026-12-20

Moved misfiled `owner: FIX.376` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
