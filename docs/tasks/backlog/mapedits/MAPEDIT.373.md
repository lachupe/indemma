---
id: "MAPEDIT.373"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "24e133b3011fc00022ea95239d337a84"
requested_at: "2026-11-07T00:46:57Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.373 — this should be a hill, a proper hill. Why isnt it???

## Request and captured context

```json
{
  "context": {
    "current_room": "120978",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120978"
  },
  "created_at": "2026-11-07T00:46:57Z",
  "description": "this should be a hill, a proper hill. Why isnt it???",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "24e133b3011fc00022ea95239d337a84",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -121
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
          -121,
          2.98828125
        ]
      },
      "key": "mume:13882888",
      "map_id": "120978",
      "mmapper_cell": [
        211,
        -121,
        0
      ],
      "name": "Rolling Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:47:02.697Z"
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

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 120978 floor 17.2: +4.3 over 120955 (west), +3.5 over south, but 120977 east is 19.9 and the land north rises to 21: it is a shoulder of the neighbour hill, not a crest. Land words are FIX.798 (needs-verification). guard: none Owed: a picture after the next bake (MAPEDIT_373:120978:orbit:180:0.45:70. If it reads as a slope, propose height statement: 120978 above 120977 by at least 1 (not written; raises the nest hill ove).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
