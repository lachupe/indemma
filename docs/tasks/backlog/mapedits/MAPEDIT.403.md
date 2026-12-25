---
id: "MAPEDIT.403"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8856f49ab4bf1b9fc00164bfd74423b4"
requested_at: "2026-11-07T01:09:27Z"
covered_by: "FIX.375"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 a52f2e3a7d2044bb the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.403 — this whole line to the south is missing a side to the west. there is no exit west!

## Request and captured context

```json
{
  "context": {
    "current_room": "11482",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11482"
  },
  "created_at": "2026-11-07T01:09:27Z",
  "description": "this whole line to the south is missing a side to the west. there is no exit west!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8856f49ab4bf1b9fc00164bfd74423b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          243,
          -173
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
          243,
          -173,
          0.84175443649292
        ]
      },
      "key": "mume:10565567",
      "map_id": "11482",
      "mmapper_cell": [
        243,
        -173,
        0
      ],
      "name": "Field of Stumps"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:25:11.156Z"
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

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a side drawn open where the room has no exit is FIX.375 (open until that fix lands).

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B4 (open-land sides with no exit that look walkable; FIX.375 and this ticket are listed under B4 in docs/tasks/blocks/BLOCKS.md). 11482 west is closed, no exit, in edges.json. A side rule, not a hand edit: left for the Caves session.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
