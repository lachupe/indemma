---
id: "MAPEDIT.1086"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b774c0d7f8c332720cd474ca62a2dbd6"
requested_at: "2026-11-19T01:22:08Z"
covered_by: "FIX.791"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 5c7cea37214eae93 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1086 — instance

## Request and captured context

```json
{
  "context": {
    "current_room": "111965",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111965"
  },
  "created_at": "2026-11-19T01:22:08Z",
  "description": "instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b774c0d7f8c332720cd474ca62a2dbd6",
  "rooms": [
    {
      "authored": {
        "centre": [
          590,
          -63
        ],
        "frame": "space:hilly-forests-of-the-emyn-nu-fuin",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          590,
          -63,
          2.72758150100708
        ]
      },
      "key": "mume:5457181",
      "map_id": "111965",
      "mmapper_cell": [
        589,
        -63,
        0
      ],
      "name": "Dark Valley in the Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:22:13.650Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The hand's two-room stack of Hilly Forests 111885 over Dark Valley 111965 (space:hilly-forests-of-the-emyn-nu-fuin, FIX.52 V) is turned down. Dark Valley in the Hills 111965 is a one-room instance (space:dark-valley-in-the-hills) entered down from 111885, which stands in the world. Spec hand_20261119_emyn_nu_fuin.json (--force over the outside-towns spec's stack entry). Undo: drop the two lines (the outside-towns stack comes back with its apply). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Actually place the room in the world west of the upper room (and a bit lower)

Capture rooms: 111965, 1086

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> My bad! This actually should be a room in the world one east and terrain wise lower then 111885

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
