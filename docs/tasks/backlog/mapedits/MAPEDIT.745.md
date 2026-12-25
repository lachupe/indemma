---
id: "MAPEDIT.745"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a2b1dadfa68cd6299ba22cbb6671c3fc"
requested_at: "2026-11-14T16:19:46Z"
implementers: ["8e6e850d-ae1f-4f81-a3ea-1b8d1f3321f9", "mapedit-745"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.745 — exit south is not blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "5444",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5444"
  },
  "created_at": "2026-11-14T16:19:46Z",
  "description": "exit south is not blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a2b1dadfa68cd6299ba22cbb6671c3fc",
  "rooms": [
    {
      "authored": {
        "centre": [
          290,
          -86
        ],
        "frame": "space:the-stoor-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-stoor-village",
        "position": [
          290,
          -86,
          0
        ]
      },
      "key": "mume:14458716",
      "map_id": "5444",
      "mmapper_cell": [
        290,
        -86,
        0
      ],
      "name": "A Small River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:19:51.427Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line stoor-river-gorge (cliff): the closed sides of the Stoor village river rooms: 5444 south and west, 5445 west, north and east, 5441 north, 5442 east and south, 5443 north, west and south ("the mighty canyon walls", "a gorge sixty feet deep. The cliffs rise sheerly"). Shows after the bake. Undo: drop the line. Visual acceptance: pending.

## Fix 2026-11-22 (branch fix/miniature-walls, walls worker)

Same cause and fix as MAPEDIT.750 (the stoor-river-gorge hand line was never read in the village's frame; frames now read hand lines, bake/side_frames.py). 5444 south is the same edge as 5443 north: water on both sides (picture o745), see the caveat on MAPEDIT.750.
Pictures before: ../storage/tmp/walls (arch)/before1, before2. NEEDS THE LANDING BAKE (sides); not seen after.

## Water sides 2026-11-22 (walls worker)

The user, 2026-11-22, on closed sides across open water: "If i requested the rooms to connect, then leave this connection as is - i asked for several rivers to flow under the bridges, where the room was missing." No class rule: water to water stays open unless a ticket asks for a barrier there.
This ticket asks for the barrier (5444 south = 5443 north, water on both sides). Same as MAPEDIT.750: the hand line stoor-river-gorge names the side, but no piece may stand in water (T9), so nothing is drawn until the bake lets a hand line's pieces stand in water. Stays open.

## Walls worker round 3, 2026-11-22

Fix on fix/miniature-walls: as MAPEDIT.750 (line stoor-river-rapids: 5444 south / 5443 north, rocks across the river).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South of 5444 across the pond is only a broken line of separate rocks with open water between them; it reads swimmable, not blocked.

Look at: 5444-close, 5444-side-south

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.745/5444-play-south.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.745/5444-side-south.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.745/5444-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.745/5444-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The rapids stood (12 rocks) but the side's water spans were exempt from filling and, in the village's frame (no water sheet), the rocks stood 0.6-2.7 over the bed, reading as pebbles. Fix: a hand line closes its whole side, land or water (close_side(whole)), rapids fill the water too, stand at least 1.8 tall and close over 0.7 of their base. Offline (frame lay of space:the-stoor-village): 14 rocks, tops 1.45-2.2, widest gap 0.24. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> From above the rock line across the pond is still separate rocks with water between them, and the pond's water runs on past the line's west end.

Look at: 5444-close, 5443-play-south (water west of the rock row)

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.745/5444-play-south.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.745/5444-side-south.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.745/5444-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.745/5444-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: south of 5444 the line across the pond is still separate rocks with water between them, and the pond runs on past its west end.

Look at: 5444-close, 5444-play-south

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.745/5444-play-south.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.745/5444-side-south.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.745/5444-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.745/5444-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Carried over from MAPEDIT.700 (2026-12-21)

The user, 2026-11-13, from room 5443: "there is no exit north!" View 5443 north too. Caution: the user's answer of 2026-11-22, "connections across water stay open", pulls against both requests; reconcile it, do not guess.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

No change made. Read from the baked data of 2026-12-23 12:31 (it carries FIX.375 and the hand line stoor-river-rapids): 5444 south (= 5443 north) holds 15 rocks, tops 1.72-2.10, no gap at 1.7 in a 0.1 sampling of the whole side; 5443 west and 5444 west hold rocks too. So by the data the side is closed. Not proven: that it READS closed; the verifier of 2026-11-22 saw separate rocks, and no picture was taken since. View 5444 south and 5443 north. Branch claude/mapedit-745-f289b5 @ 240a21927b, no commit.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
