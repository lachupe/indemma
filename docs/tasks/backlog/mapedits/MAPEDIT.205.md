---
id: "MAPEDIT.205"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f074f0e438c953cd981bf7710c90e92"
requested_at: "2026-10-31T12:34:43Z"
implementers: ["f9bb1a24-d614-4161-b5d4-9ca796eaa82e", "mapedit-205"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.205 — plank in this case is a bridge. this room is a bridge room

## Request and captured context

```json
{
  "context": {
    "current_room": "110131",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110131"
  },
  "created_at": "2026-10-31T12:34:43Z",
  "description": "plank in this case is a bridge. this room is a bridge room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1f074f0e438c953cd981bf7710c90e92",
  "rooms": [
    {
      "authored": {
        "centre": [
          75.0,
          -46.0
        ],
        "frame": "space:mine-shaft",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:mine-shaft",
        "position": [
          75.0,
          -46.0,
          0.0
        ]
      },
      "key": "fp:e6a21ccf3b79",
      "map_id": "110131",
      "mmapper_cell": [
        75,
        -46,
        0
      ],
      "name": "Plank"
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

## Batch 2026-10-31

Not done in the 2026-10-31 batch: a room is a bridge when it holds a span prop (`bridge`, data/props/rules.json, PathRules.is_bridge()); Plank 110131 needs one, but room props are not in the hand layout layer the batch writes. Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): Plank 110131 is a bridge room: a span prop bridge@east in its hand line (spec hand_20261107_e1_blue_mountains.json); the after capture shows a railed plank deck across the room running east-west. Undo: drop the 110131 line. Visual acceptance: pending.

Capture rooms: 110131

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 110131 shows only a small wooden plank stub in a rock corridor, not a bridge room spanning anything.

Look at: 110131 close

Pictures:
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.205/110131-play-north.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.205/110131-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.205/110131-overview.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.205/110131-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): No commit; verified 2026-11-27 failed: 110131 shows a small plank stub in a rock corridor, not a bridge room spanning anything. Owner: other: bridge room model/layout. Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.146 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Today's bake: 110131 is a bridge (hand prop bridge@east), dry bed; RoomFloor lays its floor 4.5 under the deck, darkened (read in code, not seen). No change made, no commit. Needs a picture: plank-110131:110131:orbit:0:0.6:14, plank-east:110131:eyes:270. Water is heard below in the room's words; none is drawn (not asked).

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
