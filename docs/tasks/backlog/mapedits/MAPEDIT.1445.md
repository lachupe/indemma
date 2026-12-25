---
id: "MAPEDIT.1445"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "04c4f7207a4e98457c225f0e0c0b6b7b"
requested_at: "2026-12-12T02:16:17Z"
implementers: ["51ffb73f-aefd-443b-9b0b-b3c8e25b0cea", "mapedit-1445"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1445 — And current roofs also do not fit, there is a gap between roofs and the walls

## Request and captured context

```json
{
  "context": {
    "current_room": "8010",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8010"
  },
  "created_at": "2026-12-12T02:16:17Z",
  "description": "And current roofs also do not fit, there is a gap between roofs and the walls",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 129136,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 41.6,
      "looking_down_degrees": 28.9,
      "position": [
        5855.23,
        5.46,
        -106.12
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "04c4f7207a4e98457c225f0e0c0b6b7b",
  "rooms": [
    {
      "authored": {
        "centre": [
          393,
          -27
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -27,
          -2
        ]
      },
      "key": "mume:16630917",
      "map_id": "8010",
      "mmapper_cell": [
        397,
        -25,
        0
      ],
      "name": "The Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:16:23.404Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-east (heading about 42°, north is up on the map) from above and in front, tilted about 29° down. The player stands in the middle of The Courtyard (map id 8010), which is the viewed and current room. The figure has a cyan ring under its feet.

**What is drawn:**
- **Ground:** a large, flat courtyard paved with grey-brown patterned flagstones, with a faint leaf-like motif.
- **Walls:** pale grey-white stone walls enclose the courtyard on the far left (north-west), back (north), and right (east). Each has tall narrow gothic windows and a dark plinth at the base.
- **Openings:** two gothic arched doorways, one in the back wall and one on the right wall, with carved stone tracery above.
- **Props:** an olive-green tree in front of the left wall, a circular fountain with a basin and central jet in the lower-left foreground, a wooden market stall with a brown awning at the far left edge, and three wooden posts with lanterns (back, back-right, and right).
- **Roofs:** large sloped roofs in cream and white tile sit above the walls at upper left, top centre, and upper right. They cover the walls and extend beyond them.
- **Other:** a cyan plant or crystal at the bottom edge.

**What looks wrong against the request:**
- The request says roofs do not fit and that there is a gap between roofs and walls. The picture shows this at the top centre, where the central roof meets the back wall: a dark, black seam separates the roof eave from the wall top. The upper-left roof also shows a dark strip under its eave above the left wall (guess: the roof sits slightly above or away from the wall).
- **Also seen:** the roof edges over the right wall and at the top right appear to hover over the walls, with a brownish gap between eave and wall. The dark seams look like missing wall-top or roof geometry, not shadow alone.

**Likely target:** The Courtyard (map id 8010). Confidence is high that the request refers to this room, since it is the only captured room and the visible roof-to-wall seams match the complaint. Which specific roof piece is meant is a moderate-confidence guess, most likely the central roof at the back of the courtyard.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1445.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1194 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Already met by later landings, from data only: the 12-12 gap was the old floating lid (FIX.1194, cdb4d3b347); the houses round 8010 now wear planned elven roofs (bec85a994c, 32d3747bd9). All 24 Rivendell roofs: gable/head walls meet the roof within 0.02 m; eave sides are closed by the eave part (from its profile, not a picture). No change, no commit. Views: 8010:eyes:42, 8010:orbit:90:0.5:30. Report: <storage>/mapedit-batch/1223/sessions/1445.md

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
