---
id: "MAPEDIT.1686"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f243f8f2030032d3e64127dbee8000d4"
requested_at: "2026-12-29T00:15:35Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Walking east and west, the figure stays near the middle of the view"}
topic_plan: "self"
fast_check: "travel_zoom_smoke"
deep_check: "combat_smoke"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "c32872a9b743 2026-12-30"
landed_work: "44de256e4b93"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "44de256e4b93", "verdict": "land", "check": ["travel_zoom_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-cam.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "c32872a9b743 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1686 — when moving west or east, the camera allows the char to run ahead, and almost reach the border. So I

## Request and captured context

```json
{
  "context": {
    "current_room": "6241",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6241"
  },
  "created_at": "2026-12-29T00:15:35Z",
  "description": "when moving west or east, the camera allows the char to run ahead, and almost reach the border. So I run east, and at some point I cannot see where I  am going. The char is literally almost at the right side of the screen. Also the camera still sometimes zooms out too far and too fast",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 243522,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.6,
      "looking_down_degrees": 34.7,
      "position": [
        5502.97,
        32.99,
        734.08
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f243f8f2030032d3e64127dbee8000d4",
  "rooms": [
    {
      "authored": {
        "centre": [
          370,
          -79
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
          370,
          -79,
          2.44480299949646
        ]
      },
      "key": "mume:9012815",
      "map_id": "6241",
      "mmapper_cell": [
        370,
        -79,
        0
      ],
      "name": "Bend in the Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:15:41.643Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits high and behind the player, looking down at about 35° and turned slightly east of north (heading 7.6°). The player stands in **Bend in the Road (map id 6241)**, the current and viewed room. The character is at the bottom centre of the picture, on the road, marked by a cyan ring.

**2. What is drawn:**
- **Ground:** Sandy tan dirt covers the far north and the road. Green grass lies to the south and south-east, with a darker green patch in the middle distance.
- **Road:** A wide dirt track runs from the lower left, curves north through the centre, and then bends east toward the right edge. Another branch heads east along the lower middle.
- **West (left):** A dense cluster of dark trees and olive-green shrubs, with a grey rock outcrop at the far left edge.
- **North and far distance:** Scattered trees, bushes and a few tall tree trunks, with a hilly backdrop.
- **East (right):** Open ground, a few trees, and dark rocks at lower right.
- **South (bottom):** Round tan haystacks or bales in the foreground.
- **Labels:** None in the 3D view. The top-left panel shows the room name and "Exits: north, east, south". The top-right minimap shows the surrounding map with a white position marker.

**3. Against the request:**
- The request says the character drifts almost to the right edge when running east. In this frame the character is near the bottom centre, not the right edge. The drift therefore isn't visible here; it may only occur during movement.
- The request says the camera zooms out too far and too fast. This frame looks like a fairly high, wide framing, but one still image cannot show the zoom speed.
- **Also seen:** The bug report box at the bottom centre is open with the text "...era still sometimes zooms out too far and too fast". The chat log lists earlier mapedit tickets and "open exit south". Neither is a map defect.

**4. Likely target:** The request points at the camera controller, not a room. The most relevant captured room is **Bend in the Road, map id 6241**. Confidence is high that this is the viewed room. Confidence that the room itself is wrong is low.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Walking in any direction, the figure stays near the middle of the view
- The zoom while walking is FIX.2355

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1686.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

FEAT.900 (smooth camera with a forward lead, handed over 29 Dec) changes this; after it lands run east and west from 6241 and judge the running ahead and the zooming out again.

## Independent review 2026-12-29 · 44de256e4b93 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 44de256e4b93
- verdict: land
- check: travel_zoom_smoke
- remaining: none
- source: storage/tmp/hardening/review-cam.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
