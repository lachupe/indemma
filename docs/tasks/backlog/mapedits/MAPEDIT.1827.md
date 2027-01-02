---
id: "MAPEDIT.1827"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Pull"
request_id: "f9fbe7b1ea5223bbdf424a4cabbb214d"
requested_at: "2026-12-30T21:53:21Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "bfc1280a2243 2026-12-31"
review: {"reviewer": "independent reviewer of the Lorien round", "model": "opus", "day": "2027-01-01", "sha": "878225ba0b0a", "verdict": "land", "check": ["test_side_pieces.py"], "remaining": "lands with the bake; pictures of 21957 and 21967", "source": "<storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Pull"]
stage: "handed-over"
branch: "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3"
worktree: "mume3d-me-banks"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d-me-banks", "branch": "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3", "started": "2027-01-02T01:25:49Z"}
---

# MAPEDIT.1827 — What are this bushes in the city? Elven city??

## Request and captured context

```json
{
  "context": {
    "current_room": "21957",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21957"
  },
  "created_at": "2026-12-30T21:53:21Z",
  "description": "What are this bushes in the city? Elven city??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 255144,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 298.9,
      "looking_down_degrees": 1.4,
      "position": [
        6352,
        1.55,
        1777.7
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f9fbe7b1ea5223bbdf424a4cabbb214d",
  "rooms": [
    {
      "authored": {
        "centre": [
          423,
          -146
        ],
        "frame": "space:peleryn-of-the-guards",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          423,
          -146,
          0
        ]
      },
      "key": "mume:10019152",
      "map_id": "21957",
      "mmapper_cell": [
        423,
        -146,
        0
      ],
      "name": "Peleryn of the Guards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:53:27.956Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at eye level (height about 1.6), tilted almost level (1.4° down), and looks west-northwest (heading 298.9°, between west and north). The player is in room 21957, Peleryn of the Guards, the viewed and current room. Its exits are west and up.

**2. What is drawn:**
- **Ground:** Grey-tan cobbled stone paving covers the street and runs toward the far distance. Strips of green grass lie along the right foreground edge.
- **Left (south-west side):** A pale grey stone archway with a wooden plank panel set into it. Beyond it, a grassy green bank rises.
- **Right (north-east side):** A long pale wooden plank wall, and a low wooden picket fence with posts in the right foreground. A wooden picnic bench stands on the grass.
- **Bushes:** Dense, leafy green shrubs sit in clumps along both edges of the path, in the centre and on the left and right. Those in the centre-foreground are the most prominent.
- **Trees:** Tall trees with pale grey trunks and yellow-gold foliage line the street, with a green-leaved tree on the right.
- **Labels:** A tooltip reads "Tree, north side", over a tree in the centre. The top-left shows "Peleryn of the Guards" and the exit list. A minimap in the top-right shows the surrounding rooms.
- **Overlay:** A bug-report box holds the typed text "What are this bushes in the city? Elven city??". The chat log shows several mapedit request lines.

**3. What looks wrong against the request:** Nothing in the geometry looks broken, so the request is a question, not a defect report. The bushes are ordinary leafy shrubs, not obviously elven. The request asks what they are, so no change is specified.

**Also seen:** The shrubs and trees appear to stand on the paving edge with no planters. The picnic bench and fence look like plain wood props. The minimap labels other places (including Caras Galadhon) but those are not among the captured rooms.

**4. Likely target:** The request most likely points at the green shrub clumps in the centre and foreground of room 21957, Peleryn of the Guards. I am fairly confident (about 75%) about the room. I am less sure whether the user wants the bush type identified or a bush asset changed.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The wild bushes at 21957 are gone; what grows there suits an elven city.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1827.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_side_compose.py, test_side_kits.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the round bushes on the paving are gone, but a ragged, reed-like hedge still runs along the north side and pieces of it float over the paving and benches; that is still wild growth in an elven city (MAPEDIT.1827/21957-player)

Look at: room 21957, the north side, and the hedge at the camera's place in the east, eye height

Pictures:
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1827/21957-player.png
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1827/21957-overview.png

## Independent review 2027-01-01 · 878225ba0b0a · independent reviewer of the Lorien round

- reviewer: independent reviewer of the Lorien round
- model: opus
- day: 2027-01-01
- sha: 878225ba0b0a
- verdict: land
- check: test_side_pieces.py
- remaining: lands with the bake; pictures of 21957 and 21967
- source: <storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
