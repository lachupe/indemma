---
id: "MAPEDIT.1844"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22c045fa9991dba716e25e9ecaa8884f"
requested_at: "2026-12-31T15:39:40Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
landed: "198b09a75d64 2027-01-01"
review: {"reviewer": "acf89d0e8d8dd7374", "model": "opus", "day": "2026-12-31", "sha": "a0c2933dfddd", "verdict": "land", "check": ["test_side_compose.py", "test_town_returns.py"], "remaining": "bake, then pictures of 3919, 105081, 18147, 7989 and Valinor 1815, 1830, 1831", "source": "<storage>/topics/town-reports-1231/REVIEW-walls.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "198b09a75d64 2027-01-01"}
stage: "live"
stage_note: "Missing to close: the rest of the work: bake, then pictures of 3919, 105081, 18147, 7989 and Valinor 1815, 1830, 1831; the builder's name, to know the review is independent (ticket_review.py attribute MAPEDIT.1844 --session=NAME); the picture check (the request stores a camera)"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
---

# MAPEDIT.1844 — why is this wall in the middle of the city??

## Request and captured context

```json
{
  "context": {
    "current_room": "3919",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3919"
  },
  "created_at": "2026-12-31T15:39:40Z",
  "description": "why is this wall in the middle of the city??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 177620,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 137.3,
      "looking_down_degrees": 1,
      "position": [
        3108,
        1.55,
        -448
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "22c045fa9991dba716e25e9ecaa8884f",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.25,
          -7
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          220,
          -7,
          0
        ]
      },
      "key": "mume:7470293",
      "map_id": "3919",
      "mmapper_cell": [
        220,
        -7,
        0
      ],
      "name": "Western End of Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:39:46.744Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (3108, 1.55, -448), looking south-east (heading 137°), level with a 1° downward tilt, at roughly eye height. The viewed room is 3919, Western End of Market Square, which the client selected. The header lists exits north, east, south and west.

**What is drawn:**
- **Ground:** Tan-beige cobblestone paving covers the whole floor of the square.
- **Central wall:** A freestanding grey stone wall segment sits in the middle of the open paving, slightly right of centre and in the foreground. It is about waist-to-chest high, with a flat, crenellated-looking top and vertical seams where several blocks meet. It has no visible link to the buildings or the city wall.
- **Behind the wall (far, south-east side):** A large grey stone building with a steep gabled roof, two chimneys with smoke, dark timber window frames and a dark wooden double door.
- **Left (north-east side, far):** A long, taller grey stone city wall with a crenellated top runs across the left of the view.
- **Props:** A hanging-lantern lamp post near the centre-left, a small rock on the left, a dark wooden cart or chest near the right-hand doorway, and a dark wooden post or stand at far left.

**What looks wrong against the request:** The request asks why the wall is in the middle of the city. The wall at the centre of the square is a standalone block with no connection to the buildings or the city wall, and it blocks the view across the open square. Nothing in the picture says it is a deliberate feature.

**Also seen:** The wall's blocks show overlapping vertical seams, which suggests several wall pieces stacked over each other. There are no arrows or labels for exits in the 3D view.

**Likely target:** Room 3919, Western End of Market Square. I am fairly sure of this, since it is the viewed room. Whether the wall belongs to this room or to a neighbouring square room is a guess I cannot confirm from the capture.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1844.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## The user's decision, 2026-12-31

"Well, fix it then. Why are you asking me which to keep and which to remove." The fallback rule is fixed for all towns: nothing on the open Fornost market square; a low stone wall or fence at Arnor Lane and in Tharbad; a hedge in Bree; a low wall in its own style in Rivendell. Other sides with the same mistake get the same cure without asking.

## Independent review 2026-12-31 · a0c2933dfddd · acf89d0e8d8dd7374

- reviewer: acf89d0e8d8dd7374
- model: opus
- day: 2026-12-31
- sha: a0c2933dfddd
- verdict: land
- check: test_side_compose.py, test_town_returns.py
- remaining: bake, then pictures of 3919, 105081, 18147, 7989 and Valinor 1815, 1830, 1831
- source: <storage>/topics/town-reports-1231/REVIEW-walls.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
