---
id: "MAPEDIT.1104"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4e060fb459eced1d67b062285a43a8e4"
requested_at: "2026-11-20T00:00:47Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1104 — no exit east, lacks a side

## Request and captured context

```json
{
  "context": {
    "current_room": "99326",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99326"
  },
  "created_at": "2026-11-20T00:00:47Z",
  "description": "no exit east, lacks a side",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4e060fb459eced1d67b062285a43a8e4",
  "rooms": [
    {
      "authored": {
        "centre": [
          255,
          -168.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          255,
          -168,
          -0.0777608677744865
        ]
      },
      "key": "fp:52dbfc7652c7",
      "map_id": "99326",
      "mmapper_cell": [
        253,
        -168,
        -1
      ],
      "name": "Glanduin Delta"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:00:52.906Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): a side or wall missing, a door or arch with no wall: the class is FIX.597; fixed with it.

## Water sides 2026-11-22 (walls worker)

The user, 2026-11-22, on closed sides across open water: "If i requested the rooms to connect, then leave this connection as is - i asked for several rivers to flow under the bridges, where the room was missing." No class rule: water to water stays open unless a ticket asks for a barrier there.
99326 east has no room across (one-sided) and the user asks for a side; its pieces stand only on the dry northern half (thicket, reeds, y -2695..-2688), the southern half is water and lays nothing (T9, side_water.out_of_water()). A hand line would meet the same rule; needs the bake to let a hand line's pieces stand in water. Stays open.

## Walls worker round 3, 2026-11-22

Fix on fix/miniature-walls: hand line mapedit1104-glanduin-delta-east, kind rapids (stones and rocks across the shallows, the one hand kind laid in water; not reeds), on 99326 east, from its words "a kind of flooded valley ... not very comfortable to walk across". Undo: delete the line. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East of 99326 is still open water to the horizon: one lone boulder and a few small rocks, no closed side and no rocks across the water.

Look at: 99326-side-east, 99326-play-east

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1104/99326-play-east.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1104/99326-side-east.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1104/99326-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1104/99326-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

99326 is drawn smaller than its cell (0.707): its side is laid by the small-room path, which read no hand line's water rule and exempted the water. Fix: that path closes a hand line's whole side too and lifts its river rocks over the water. Offline: 99326 east 21 rocks along the whole side, widest gap 0.05. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: east of 99326 is still open water to the horizon on the right half; the rocks are one boulder and a clump to the north-east, not a closed side.

Look at: 99326-side-east, 99326-close

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1104/99326-play-east.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1104/99326-side-east.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1104/99326-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1104/99326-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: east of 99326 is still open water; a few boulders to the north-east, no closed side.

Look at: 99326-side-east

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1104/99326-play-east.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1104/99326-side-east.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1104/99326-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1104/99326-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 99326 E: 100% at 1.0, 52% at 1.7 (gap 4.0), rocks in water Owed: a picture after the next bake (FIX.375 (says it may already read closed); m1104:99326:side:east).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
