---
id: "MAPEDIT.1840"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a418047f726c169d734a9a722ba573be"
requested_at: "2026-12-31T15:26:50Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
landed: "198b09a75d64 2027-01-01"
review: {"reviewer": "acf89d0e8d8dd7374", "model": "opus", "day": "2026-12-31", "sha": "a0c2933dfddd", "verdict": "land", "check": ["test_town_returns.py"], "remaining": "bake with the edges step, then pictures of 104478, 1757 and 1644", "source": "<storage>/topics/town-reports-1231/REVIEW-walls.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "198b09a75d64 2027-01-01"}
stage: "live"
stage_note: "Missing to close: the rest of the work: bake with the edges step, then pictures of 104478, 1757 and 1644; the builder's name, to know the review is independent (ticket_review.py attribute MAPEDIT.1840 --session=NAME); the picture check (the request stores a camera)"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
---

# MAPEDIT.1840 — This wall is swrong here

## Request and captured context

```json
{
  "context": {
    "current_room": "104478",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104478"
  },
  "created_at": "2026-12-31T15:26:50Z",
  "description": "This wall is swrong here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 94712,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 297.6,
      "looking_down_degrees": -1,
      "position": [
        -16,
        1.55,
        672
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a418047f726c169d734a9a722ba573be",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -77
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
          25,
          -77,
          0
        ]
      },
      "key": "mume:15332904",
      "map_id": "104478",
      "mmapper_cell": [
        25,
        -77,
        0
      ],
      "name": "Lhun Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:26:56.947Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands in Lhun Street (map id 104478, the viewed and current room) at about 1.6 units height, looking slightly down (about -1°). The heading is 297.6°, between west and north-west, so the view faces roughly west-north-west. The room has exits north, east, south and west. The field of view is 72°.

**2. What is drawn:**
- **Ground:** Large grey-brown flagstones fill the lower half of the view, with a darker tint toward the bottom edge.
- **Wall (centre, straight ahead):** A long low wall of pale tan stone runs across the middle of the view. Its top is a row of tall, square block-like merlons with gaps between them. The lower courses are darker and blend into the ground. A floating label "Wall Relief" sits over its right side.
- **Left:** A white building wall with an arched window and a dark slate roof edge.
- **Right and background:** Bare trees and snowy or pale ground beyond the wall, under a dusk/night sky with stars.
- **Figures:** None visible.
- **Overlay:** A bug-report box reads "This wall is swrong here", which is the request text (apparently "wrong" misspelled).

**3. What looks wrong against the request:**
- The request says the wall is "swrong" without specifying how. The wall itself is the object in question: the "Wall Relief" at the centre of the view.
- The merlons look like separate upright blocks rather than a continuous crenellated top, and the lower part of the wall appears faded or partly transparent, merging with the ground.
- Also seen: the wall's base seems sunk or blurred into the flagstones, and the lower courses look semi-transparent.

**4. Likely target:** The "Wall Relief" object in Lhun Street, map id 104478. I am fairly confident about the room, since it is the viewed room and the label matches the wall. I am less sure of the exact defect; the faded base and block-like merlons are guesses based on the picture.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1840.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture of main, 2026-12-31

104478 looking west on 731735053e: the town wall is gone, but a blank 1.6 m slab (grey_havens/bay-plain) stands alone on the open paving. Not fixed; it is joined to the rule fix for stray walls on mapedit/town-walls-1231.

## Independent review 2026-12-31 · a0c2933dfddd · acf89d0e8d8dd7374

- reviewer: acf89d0e8d8dd7374
- model: opus
- day: 2026-12-31
- sha: a0c2933dfddd
- verdict: land
- check: test_town_returns.py
- remaining: bake with the edges step, then pictures of 104478, 1757 and 1644
- source: <storage>/topics/town-reports-1231/REVIEW-walls.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
