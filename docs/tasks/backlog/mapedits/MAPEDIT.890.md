---
id: "MAPEDIT.890"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c6e3a0cbb89a7b8ac46d8291c4a5f96d"
requested_at: "2026-11-16T21:17:53Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 db456c340fa6e461 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.890 — north needs a huge tree icon

## Request and captured context

```json
{
  "context": {
    "current_room": "121458",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121458"
  },
  "created_at": "2026-11-16T21:17:53Z",
  "description": "north needs a huge tree icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c6e3a0cbb89a7b8ac46d8291c4a5f96d",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -115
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
          209,
          -115,
          3.10971474647522
        ]
      },
      "key": "mume:854997",
      "map_id": "121458",
      "mmapper_cell": [
        209,
        -115,
        0
      ],
      "name": "Stand of Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:17:58.457Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Inside a Tree's instance (space:inside-a-rotten-tree) is now drawn at 121458's north way by a big hollow trunk, Tree_Trunk_Giant_Chamber.glb, 0.8 cell, its north face flush with the cell edge (spec hand_20261116_rotten_tree.json). The model is a living tree; a dead decayed tree would need a new model (row text in the batch notes). Undo: drop the portal. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> No tree yet

Capture rooms: 121458

## Acceptance 2026-11-28: broken

The user's words (tools/accept.py, 2026-11-28-1321.json):

> Yes, but the tree right now takes like the whole room. Make it smaller, push it as far north as possible, may be even squeeeze in with the northern room.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2251.json):

> North, the tree has to be NORTH

## Retake 2026-12-20

The verifier could not answer from the pictures (tools/verify_tickets.py apply): The huge trunk is visible, but the views do not show where the north boundary runs beneath its footprint. The eye-height north view clips the model.
Missing view: Room 121458 from above with north up and the outlines of 121458 and north neighbor 121459 visible, plus an eye-height northward view from the south half of 121458.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
