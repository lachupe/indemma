---
id: "MAPEDIT.1351"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "57fb8d6ee5a2621ab47afa019ebc492b"
requested_at: "2026-12-02T22:06:12Z"
follows: "MAPEDIT.1326"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "c3fd92fc1460f6be206038239013e744cb7355f1a064e2e39527de04d740587a", "cameras": ["112685|1084.67:65.69:353.27:1.7:51.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-player.png", "<keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the road two cells west of room 112685 now runs straight north-south as a broad cobbled road instead of the diagonal twisting track of the request picture (112685-player, left of centre; 112685-play-west; 112685-overview)."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1351 — Fix the road 2w, it twists unexpectedly

## Request and captured context

```json
{
  "context": {
    "current_room": "112685",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112685"
  },
  "created_at": "2026-12-02T22:06:12Z",
  "description": "Fix the road 2w, it twists unexpectedly",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 151080,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.7,
      "looking_down_degrees": 51.3,
      "position": [
        1084.67,
        65.69,
        353.27
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "57fb8d6ee5a2621ab47afa019ebc492b",
  "rooms": [
    {
      "authored": {
        "centre": [
          95,
          -54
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
          95,
          -54,
          2.01256799697876
        ]
      },
      "key": "mume:4050975",
      "map_id": "112685",
      "mmapper_cell": [
        95,
        -54,
        0
      ],
      "name": "Scrub-covered Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.452Z"
  }
}
```

## What the picture shows

**View:** The camera is high (y ≈ 66) and tilted about 51° down, looking roughly north (heading 1.7°). The viewed room is 112685, "Scrub-covered Hills," but no room boundary is clearly visible, so the view is only loosely tied to it.

**What is drawn:**
- **Ground:** Olive-green grass on the left and far right. Brownish dirt covers the centre and lower right. Thin pale lines cross the terrain in a grid.
- **Road:** A grey-brown cobbled or dirt track runs from the top edge (around x 370) down through the centre. A second track curves from lower-left (around 400, 520) up and right toward the middle (around 620, 340). A north-south branch runs at the bottom centre (around x 500, y 520 to 800).
- **Buildings:** A timber-frame house top-left, a small tower-like shed beside it, a larger shingled stone house top-centre, a wooden house centre-left (around 370, 210), a small house centre (around 770, 340), and a plank barn right of centre (around 900, 270).
- **Walls and fences:** Low stone walls enclose a field left (about 60–260, 210–370) and a crop field right (about 1050–1460, 180–320). A stone wall runs along the bottom centre (about 650–885, 510). A hedge runs down from about (850, 340) to (880, 500).
- **Props:** Dark round boulders scattered near the road (around 630, 220; 485, 288; 603, 310). A well top-right (around 915, 105). Bushes, trees and grey rocks around the edges.
- **Labels:** None visible.

**What looks wrong against the request:** The request says the road "twists unexpectedly," but I cannot tell which road segment is "2w" from the picture. The most irregular stretch is the diagonal track from (400, 520) to (620, 340), which bends sharply where it meets the central road. This is a guess.

**Also seen:** The thin pale grid lines look like room-boundary markers, not terrain. Boulders sit on the road edge.

**Likely target:** Room 112685 "Scrub-covered Hills" (guess, moderate confidence). The context lists no other rooms, so I cannot name the exits of "2w" or confirm the road's path.

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1351.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1390 (A path over an empty cell between two rooms in line twists, and is a trail between two roads).

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-player.png
- <keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1351/2026-12-24-112685-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
