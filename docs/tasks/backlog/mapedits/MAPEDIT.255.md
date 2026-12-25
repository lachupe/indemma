---
id: "MAPEDIT.255"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8a3d7ebbda87eae21f3ccaa981be0204"
requested_at: "2026-10-31T23:04:04Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 684019ffc83d88a5 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.255 — this two rooms could be just squeezed in in that one room available

## Request and captured context

```json
{
  "context": {
    "current_room": "110540",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110540"
  },
  "created_at": "2026-10-31T23:04:04Z",
  "description": "this two rooms could be just squeezed in in that one room available",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8a3d7ebbda87eae21f3ccaa981be0204",
  "rooms": [
    {
      "authored": {
        "centre": [
          63.0,
          -89.0
        ],
        "frame": "space:whitewashed-kitchen",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:whitewashed-kitchen",
        "position": [
          63.0,
          -89.0,
          0.0
        ]
      },
      "key": "fp:09c490f957fc",
      "map_id": "110540",
      "mmapper_cell": [
        63,
        -89,
        0
      ],
      "name": "Whitewashed Kitchen"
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

## Batch 2026-11-01

Done: space:whitewashed-kitchen is a miniature (was portal): 110540 and 110541 squeezed into the one free cell (63,-89) east of Path by a Back Door 110539 (both rooms in that cell by intent). Spec hand_20261101_harlond.json. Picture: ~/mume/storage/mapedit-batch/2026-11-01/B/110540-play.png. Undo: drop the line. Visual acceptance: pending.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> 110540 and 110541 got to swap places. They are in incorrect positions

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds since the acceptance, no edit: in the kitchen miniature the Whitewashed Kitchen 110540 takes the west cell (62,-89) and the Large Garden 110541 the east cell (63,-89, storey 1) (tools/place_by_hand/hand_20261115_trivial.json, written after the 2026-11-15 acceptance). Undo: drop those two lines. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> It is done, but there is a strange yellow arrow accross the screen? Are the two room in the same miniature? Do they even have to be in one?

Capture rooms: 110540

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> A yellow arrow still runs across the screen from the room; two-room miniature unclear

Look at: 110540 overview and close showing the arrow gone

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.255/110540-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.255/110540-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.255/110540-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
