---
id: "MAPEDIT.1454"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0fd59fa171fb5afac8e0de2a94f67121"
requested_at: "2026-12-16T17:07:17Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1454 — This is getting ridiculous

## Request and captured context

```json
{
  "context": {
    "current_room": "118157",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118157"
  },
  "created_at": "2026-12-16T17:07:17Z",
  "description": "This is getting ridiculous",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 56188,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 302,
      "looking_down_degrees": 55.9,
      "position": [
        3045.77,
        13.17,
        653.34
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "0fd59fa171fb5afac8e0de2a94f67121",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -89
        ],
        "frame": "space:fields-of-combe",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216,
          -76,
          1.28608691692352
        ]
      },
      "key": "mume:8925077",
      "map_id": "118157",
      "mmapper_cell": [
        248,
        -89,
        0
      ],
      "name": "Blue Trout Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:07:23.415Z"
  }
}
```

## What the picture shows

**View:** The camera is high, looking down about 56 degrees, with a heading of 302 (between west and north-west, so north is up-left on the map). The view centres on the Blue Trout Inn (map id 118157), which is both the current and the viewed room.

**What is drawn:**
- **Ground:** Muddy grey-brown dirt over the whole picture, slightly darker toward the bottom and edges.
- **Pale stone building (upper centre):** A large, hollow, square-ish structure of light tan blocks with an open dark courtyard in the middle. Its walls are stacked, stepped blocks with some recessed doorway-like openings, mainly on the north-west side.
- **Wooden building (right and lower right):** Darker timber walls with plank panels and lattice-style windows. It forms an L or ring running down the right side and along the bottom, with a wooden walkway or deck extending toward the bottom centre.
- **Low wall or path (left):** A brownish stone or cobble strip running diagonally from the pale building toward the left edge.
- **Props:** Yellow-green shrubs and bushes scattered across the ground, orange-brown patches at upper left, dark rounded rocks in the lower centre, a pale-trunked tree with green foliage at the right edge, and a dark cloth-like shape at top right.
- **Figure:** A small figure stands near lower-right centre, marked with a cyan ring (likely the player indicator).

**What looks wrong against the request:** The request ("This is getting ridiculous") names no specific object, so I cannot tie a defect to a particular exit or piece.

**Also seen:**
- The pale stone walls have jagged, stacked edges and overlapping blocks where they meet the timber section.
- The wooden walkway at lower centre seems to overlap and stack at odd angles, with a dark gap beneath it.
- The timber walls near the bottom right look layered over each other rather than cleanly joined.

**Likely target:** Blue Trout Inn, map id 118157. Confidence is moderate (about 60%), since it is the only captured room and the wooden and stone structures are its likely walls, but the request is too vague to be certain.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Root cause (2026-12-16)

A drawing fault, not only this place: FIX.1194 (a lid sits on its walls: the upper part is stacked plank boxes), FIX.793.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1454.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1194 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

No change made. Thick kit walls in this 1/6 miniature were fixed by 758dd9909d (FIX.1194), and the 12-23 bake data shows them thin. Both 118157 and the Farmer's House 118156 carry a Timbered_House model as lid; the inn's is hidden while the player is inside (FEAT.293). Not proven: whether 118156 now keeps its lid (the 12-19 check saw none) and how it looks on screen. Branch claude/mapedit-1454-c6a6c8 @ 240a21927b (no commit). Views: blue-trout:118157:orbit:0:0.5:12, mapedit1454-outside:118133:orbit:0:0.5:12. Pickup was refused: the ticket has no written acceptance.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
