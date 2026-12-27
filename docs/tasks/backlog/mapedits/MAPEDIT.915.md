---
id: "MAPEDIT.915"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab88c9e31a039c4322a9876552b55618"
requested_at: "2026-11-17T14:03:24Z"
implementers: ["3c62fd97-50b1-44a3-9966-0f198f3d4c4e", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit orphans", "Mapedits", "Ten map edits 1227"]
user_word: {"quote": "1 close", "day": "2026-12-27", "source": "chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-27"
---

# MAPEDIT.915 — city walls, at least here, do not stack together. there are gaps between them

## Request and captured context

```json
{
  "context": {
    "current_room": "1667",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1667"
  },
  "created_at": "2026-11-17T14:03:24Z",
  "description": "city walls, at least here, do not stack together. there are gaps between them",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ab88c9e31a039c4322a9876552b55618",
  "rooms": [
    {
      "authored": {
        "centre": [
          43,
          -82
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          43,
          -82,
          0
        ]
      },
      "key": "mume:1062669",
      "map_id": "1667",
      "mmapper_cell": [
        43,
        -82,
        0
      ],
      "name": "Shipyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:03:30.095Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fix 2026-11-25 (branch fix/solo-batch-1, with FIX.545 part 1; decided alone, the user away)

The gaps were in the city ring standing along the shipyard's water side. With FIX.545's open-shore rule (bake/city_ring.py
open_shore(): a harbour town's side on the water whose words name no wall stands open) no ring stands on the Shipyard's
gulf side at all: the quay runs open to the water. Picture (preview bake): `<storage>/solo1-shots/r2/1667-play.png`.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> At the shore north-east of 1667, the dark crenellated east city wall, a white elven wall run and an olive low slab meet end to end without joining, with a light gap at the corner. Whether the ring closes there cannot be confirmed.

Look at: 1667 overview, the north-east corner where the east city wall meets the shore walls by the pier

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.915/1667-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.915/1667-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.915/1667-overview.png
- <storage>/ticket-shots/2026-11-26-0419/MAPEDIT.915/1667-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/solo-batch-1 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 1667, 2026-11-17: "city walls, at least here, do not stack together. there are gaps between them". Read: `plan_ring()` in `bake/side_pieces/city_ring.py` drops the shore sides before it lays the ends, so the last wall has no return or end piece. The evidence is of 2026-11-26. If a new picture still shows the gap: every ring end at a shore closes against the next wall or has an end piece.

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). No ring-wall gap seen at 1667 from two views; the request has no stored camera, so this does not prove the gaps gone.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o1667, x1667: the shipyard is open to the water behind a quay edge; no city wall pieces with gaps between them in either view. Looks met; waits for the user's look. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Closed by the user, 2026-12-27

> 1 close

Source: chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
