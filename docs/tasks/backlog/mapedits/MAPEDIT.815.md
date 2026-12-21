---
id: "MAPEDIT.815"
kind: "mapedit"
status: "parked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "002e973392adefb13a3a599852ec621a"
requested_at: "2026-11-15T00:55:50Z"
---

# MAPEDIT.815 — addition, render a "trunk" a tree hull and place it in the middle. There may be no paved road of cou

## Request and captured context

```json
{
  "context": {
    "current_room": "109563",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109563"
  },
  "created_at": "2026-11-15T00:55:50Z",
  "description": "addition, render a \"trunk\" a tree hull and place it in the middle. There may be no paved road of course!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "002e973392adefb13a3a599852ec621a",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -161
        ],
        "frame": "space:inside-the-tree-trunk",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-the-tree-trunk",
        "position": [
          248,
          -161,
          0
        ]
      },
      "key": "mume:14026702",
      "map_id": "109563",
      "mmapper_cell": [
        248,
        -161,
        0
      ],
      "name": "Inside the Tree Trunk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:55:59.381Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The trunk stands on that line as Tree_Trunk_Giant_Chamber (one opening) until the two-sided hull is made: row building:tree-trunk-hull-through added to docs/model-requests.md (not generated).
Batch: tools/place_by_hand/hand_20261115_tree_trunk.json; docs/model-requests.md. Visual acceptance: pending.
Model request: `building:tree-trunk-giant-chamber` (installed, ready: placement only) in docs/model-requests.md (2026-11-15)

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No tree trunk is seen anywhere, and the floor of 109563 is paved brick, which the user ruled out.

Look at: room 109563, MAPEDIT.815/109563-close.png (paved floor, no trunk)

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.815/109563-play-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.815/109563-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.815/109563-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.815/109563-close.png

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Nothing changed to the words: the floor is still a paved brick road and no trunk / tree hull stands in the middle; only bushes and boulders ring the room.

Look at: room 109563, whole room (109563-close.png)

Pictures:
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.815/109563-play-north.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.815/109563-play-south.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.815/109563-overview.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.815/109563-close.png

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The paved road is gone: 109563 has an earth floor (109563-close.png, towns/109563-eyes0.png). But no trunk or tree hull is drawn; the room is an open ring of bushes and boulders under the sky, and the pit 'mossytangle' is a grey box rim. No outside view shows a trunk in the middle either. Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:
- <storage>/ticket-shots/1117-m1115bb/MAPEDIT.815/109563-play-north.png
- <storage>/ticket-shots/1117-m1115bb/MAPEDIT.815/109563-play-south.png
- <storage>/ticket-shots/1117-m1115bb/MAPEDIT.815/109563-overview.png
- <storage>/ticket-shots/1117-m1115bb/MAPEDIT.815/109563-close.png

## Decision 2026-11-17: later

The user (2026-11-17): "I'd say let the ticket be. Some time later we get to this." What it needs then (the user): "We need trunk model for
the outside icon and we need sort of 'inside the trunk' outfit for the inside rooms": the outside, `building:tree-trunk-hull-through`
(docs/model-requests.md, no prompt yet; stand-in Tree_Trunk_Giant_Chamber between 12075 and 12076); the inside, bark walls round 109563 and
109565 (no bark wall kit exists; Forest_Floor_Tile_Roots is the one fitting piece). The earth floor of 109563 (room_materials.gd) is landed.


## Model plan (2026-12-11)

- Thing: `building:tree-trunk-hull-through (stand-in: installed building:tree-trunk-giant-chamber, one opening)`
- Classification: ALREADY-WANTED
- Place: map room 109563 Inside the Tree Trunk (the Road to Tharbad), between At a Huge Tree 12075 and At the Edge of a Clearing 12076
- Culture: woodland (an ancient living tree; neutral Eriador, Bree-land)
- Tone: living, mossy, wholesome, quiet
- Existing models checked: request list row building:tree-trunk-hull-through (requested, MAPEDIT.815 named in it); the giant chamber is installed, one opening; the verifier of 2026-11-16 saw no trunk and a paved floor
- Verdict: Row exists. The bark wall kit inside is the chamber's own interior (living heartwood dome); no second row until the hull is placed.
- Importance: P2

Waits on model: building:tree-trunk-hull-through

## Map-edit package 2026-12-21

It waits for a model. 109563. Row building:tree-trunk-hull-through. The user: "I'd say let the ticket be. Some time later we get to this."
