---
id: "MAPEDIT.410"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0213525c8c3a1563d0d7e1cdccec1339"
requested_at: "2026-11-07T01:14:49Z"
covered_by: "FIX.375"
landed: "be9342e04fb9 2026-12-23"
landed_work: "1df67937b98f"
asked_user: "2026-12-24 be9342e04fb9 7163b7fe6ddeedfb the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.410 — no exit south

## Request and captured context

```json
{
  "context": {
    "current_room": "11435",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11435"
  },
  "created_at": "2026-11-07T01:14:49Z",
  "description": "no exit south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0213525c8c3a1563d0d7e1cdccec1339",
  "rooms": [
    {
      "authored": {
        "centre": [
          235,
          -168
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
          235,
          -168,
          0.412066906690598
        ]
      },
      "key": "mume:3250077",
      "map_id": "11435",
      "mmapper_cell": [
        235,
        -168,
        0
      ],
      "name": "The Parched Plain"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:15:02.155Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.375.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.375 (open); stays open until that fix lands.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o410): 11435 south is a short fence and thicket (21 pieces, 2026-11-22 bake): broken stretches with gaps. Not the phantom-wall cause; a thin course. For the user's look after the scree/heap fix lands (not scree here). Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: FIX.375; the walls look of 2026-11-22 found a thin fence and thicket course with gaps, no hand line.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B4 (open-land sides with no exit that look walkable; FIX.375, listed under B4 in docs/tasks/blocks/BLOCKS.md). 11435 south and west are closed, no exit, in edges.json. A side rule, not a hand edit: left for the Caves session.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
