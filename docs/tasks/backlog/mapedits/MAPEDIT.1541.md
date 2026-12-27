---
id: "MAPEDIT.1541"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4aced99f39c19e6e968175ad292ae665"
requested_at: "2026-12-26T11:38:53Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
track: "House kit track"
user_word: {"quote": "MAPEDIT.1541 (empty Bree miniature), It was started, actually close it", "day": "2026-12-27", "source": "chat with the coordinator, Orga Small", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-27"
---

# MAPEDIT.1541 — The Bree miniature is empty

## Request and captured context

```json
{
  "context": {
    "current_room": "117097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117097"
  },
  "created_at": "2026-12-26T11:38:53Z",
  "description": "The Bree miniature is empty",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 204762,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 32.4,
      "looking_down_degrees": 37.5,
      "position": [
        2953.33,
        42.28,
        728.37
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4aced99f39c19e6e968175ad292ae665",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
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
          212,
          -78,
          1.06275475025177
        ]
      },
      "key": "mume:9090033",
      "map_id": "117097",
      "mmapper_cell": [
        212,
        -78,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T11:39:00.662Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the captured room and looks north-north-east (heading 32.4°, where 0 is north and 90 is east), tilted about 37.5° down. It is fairly high, and the player's current room is Old East Road (map id 117097), which is the viewed room.

**What is drawn:**
- **Ground:** Mostly green grass. A pale brown dirt road with ruts runs diagonally across the lower centre. A cobbled path lies at the left edge, and a reddish-brown dirt patch sits left-centre.
- **Enclosure (centre-right, far side of the road):** A flat, grass-coloured plot labelled "Bree" in grey 3D text. It is bordered on three sides by a continuous hedge and on its north-west side by a steep grey stone slope or cliff that drops from the higher ground.
- **Inside the enclosure:** Nothing but grass and one small dark mark. No buildings, walls or street lines are visible.
- **Beyond:** A small pond with a wooden hut to the north, grey boulders and a brown rock outcrop with a hut on the hilltop, and trees and bushes scattered across the view.
- **Marker:** A small cyan circle on the road near the bottom centre, which looks like a selection or cursor marker.

**What looks wrong against the request ("The Bree miniature is empty"):**
- The Bree enclosure (centre-right, labelled "Bree") shows no town structures. It should contain the miniature's buildings or room tiles but appears as bare grass inside its hedge border.

**Also seen:**
- The steep grey slope at the enclosure's north-west edge looks like a raised cliff rather than a flat tile edge, which may be part of the overlay.

**Likely target:** The request most likely points at the Bree enclosure in the centre-right of the picture, not at the viewed room. Only Old East Road (117097) was captured, so I cannot name the miniature's own room ids. Confidence that the target is the Bree enclosure: moderately high. Confidence about the cause: low, since the miniature's pieces are not in the captured context.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1541.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## The user's correction, 2026-12-26

The user: "Bree was not empty, bree only loaded very slowly. So the base of the miniature was there, but not the city". Cause from the code: on main gem.bree is a settlement, SmallTown plans and builds the houses live on a worker (small_town.gd stand/arrive) and the hedge stands before they arrive. integration/seven-towns-1226 replaces it by one ready-made model with three levels (bree_small), which needs no live plan. To check once it is in the game: how long Bree takes to appear from 117097. Not measured yet.

## Closed by the user, 2026-12-27

> MAPEDIT.1541 (empty Bree miniature), It was started, actually close it

Source: chat with the coordinator, Orga Small. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
