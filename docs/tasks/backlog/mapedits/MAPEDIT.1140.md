---
id: "MAPEDIT.1140"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "57dab6f875f4a13d8baf47055a4f29d2"
requested_at: "2026-11-20T01:15:44Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 10ac01233763e9a8 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Done", "day": "2026-12-25", "source": "tools/accept.py, 2026-12-25-0028.json", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# MAPEDIT.1140 — this whole block, like all rooms east, south etc including this one, may be placed further north. Ju

## Request and captured context

```json
{
  "context": {
    "current_room": "111408",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111408"
  },
  "created_at": "2026-11-20T01:15:44Z",
  "description": "this whole block, like all rooms east, south etc including this one, may be placed further north. Just as coordinates tell they follow. Just do the relayout",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "57dab6f875f4a13d8baf47055a4f29d2",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -78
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
          599,
          -78,
          2.6613450050354
        ]
      },
      "key": "mume:13626326",
      "map_id": "111408",
      "mmapper_cell": [
        599,
        -78,
        0
      ],
      "name": "Black Brook in a Dark Mountainous Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:15:58.446Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open with MAPEDIT.1139 (one relayout, the question is there): moving the block 3 north clashes with the chasm rooms at (600,-75) and (601,-75), and "all rooms east, south" reaches far into Mirkwood; a relayout job of its own (geo mrelax over a box) once the chasm question is answered.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-34, request 78c1ff2a28488bf23e1212514cd6244a, 2026-12-01 21:25, room Black Brook in a Dark Mountainous Grove (111408): "whole block like 4 room east X like 9 rooms south and rooms E E N W, may all be move 1 north"; picture <keep>/finds/request-pictures/78c1ff2a28488bf23e1212514cd6244a.webp.

## Answer 2026-12-08

The question: Answered with MAPEDIT.1139 (one relayout): should the chasm bottom (600,-75)/(601,-75) go under the crags as a storey below, or should the block move fewer cells?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> I think chasm now sits where it belongs, close the ticket

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: one relayout ticket. This record is the one open relayout job for the Mirkwood mountain block (Black Brook 111408, Twisted Mountain Forest 111407, Bottom of a Chasm 112027 to a full cell), folded in from MAPEDIT.1139 and MAPEDIT.1340; the clash with the chasm rooms and Mirkwood is solved in the relayout, under FIX.791.
