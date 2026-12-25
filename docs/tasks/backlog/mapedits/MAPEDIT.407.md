---
id: "MAPEDIT.407"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4748abf661c4981f551af8540e78a0da"
requested_at: "2026-11-07T01:12:50Z"
covered_by: "FIX.375"
landed: "be9342e04fb9 2026-12-23"
landed_work: "1df67937b98f"
asked_user: "2026-12-24 be9342e04fb9 edc03008bbe8e369 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.407 — no exits south !

## Request and captured context

```json
{
  "context": {
    "current_room": "11426",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11426"
  },
  "created_at": "2026-11-07T01:12:50Z",
  "description": "no exits south !",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4748abf661c4981f551af8540e78a0da",
  "rooms": [
    {
      "authored": {
        "centre": [
          236,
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
          236,
          -171,
          -1.13068950176239
        ]
      },
      "key": "mume:16673887",
      "map_id": "11426",
      "mmapper_cell": [
        236,
        -171,
        0
      ],
      "name": "At the Castle Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:16:47.157Z"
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

Look 2026-11-22 (o407): 11426 south is a row of trees and bushes; its north and west lost their pieces to a phantom town wall (an instance's room at its map cell), fixed on fix/miniature-walls (bake/side_pieces.py wall_lines(), see MAPEDIT.411). Waits for the landing bake. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South of 11426 is only a row of separate round bushes with see-through gaps between them (left and centre), so it still reads walkable, not closed.

Look at: 11426-side-south

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.407/11426-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.407/11426-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.407/11426-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.407/11426-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The side is closed by the bake's measure (no gap), but its thickets stood at random yaws and half drew the open thicket model: separate see-through bushes. Fix: a thicket lies long along its side (bake/side_pieces.py make()) and one that closes its side draws the dense model (src/runtime/world/side_draw.gd CLOSED_MODEL, runtime). Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: south of 11426 is still a row of separate round bushes with see-through gaps to the grass beyond in the middle.

Look at: 11426-side-south, centre

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.407/11426-play-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.407/11426-side-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.407/11426-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.407/11426-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
