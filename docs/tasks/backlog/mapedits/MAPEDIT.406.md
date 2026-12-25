---
id: "MAPEDIT.406"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f7f5ac7bc34aa160c7a7aebed2c2e89"
requested_at: "2026-11-07T01:12:47Z"
covered_by: "FIX.375"
landed: "be9342e04fb9 2026-12-23"
landed_work: "1df67937b98f"
asked_user: "2026-12-24 be9342e04fb9 3b94221e7e581230 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.406 — no exits south !

## Request and captured context

```json
{
  "context": {
    "current_room": "11425",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11425"
  },
  "created_at": "2026-11-07T01:12:47Z",
  "description": "no exits south !",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1f7f5ac7bc34aa160c7a7aebed2c2e89",
  "rooms": [
    {
      "authored": {
        "centre": [
          237,
          -171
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
          237,
          -171,
          -0.527768313884735
        ]
      },
      "key": "mume:10043757",
      "map_id": "11425",
      "mmapper_cell": [
        237,
        -171,
        0
      ],
      "name": "Grassy Lowlands"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:12:53.118Z"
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

Look 2026-11-22 (o406): 11425 south is a line of thicket and trees with a cliff at its west end; closed but with thin spots. No code cause found beyond the general growth course; for the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: FIX.375 (a side drawn open where the room has no exit); the walls look of 2026-11-22 found thin spots in the south thicket, no hand line.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B4 (open-land sides with no exit that look walkable; FIX.375, listed under B4 in docs/tasks/blocks/BLOCKS.md). 11425 south is closed, no exit, in edges.json. A side rule, not a hand edit: left for the Caves session.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
