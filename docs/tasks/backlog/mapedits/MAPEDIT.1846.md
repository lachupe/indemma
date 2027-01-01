---
id: "MAPEDIT.1846"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "951282248c48d77fe28654c36924ee47"
requested_at: "2026-12-31T15:42:21Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
landed: "198b09a75d64 2027-01-01"
review: {"reviewer": "acf89d0e8d8dd7374", "model": "opus", "day": "2026-12-31", "sha": "a0c2933dfddd", "verdict": "land", "check": ["test_side_compose.py", "test_side_pieces.py"], "remaining": "bake, then pictures of 104228 and 108502", "source": "<storage>/topics/town-reports-1231/REVIEW-walls.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "198b09a75d64 2027-01-01"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1846 — again, old city wall?

## Request and captured context

```json
{
  "context": {
    "current_room": "104228",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104228"
  },
  "created_at": "2026-12-31T15:42:21Z",
  "description": "again, old city wall?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 194284,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 43.8,
      "looking_down_degrees": 6.5,
      "position": [
        3108,
        1.55,
        -512
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "951282248c48d77fe28654c36924ee47",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.25,
          -3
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
          -3,
          0
        ]
      },
      "key": "mume:1666975",
      "map_id": "104228",
      "mmapper_cell": [
        221,
        5,
        0
      ],
      "name": "Arnor Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:42:28.069Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands in Arnor Lane (map id 104228), the current and viewed room. It looks northeast (heading 43.8°, between north and east), tilted down about 6.5°, with a 72° field of view. The camera is roughly at head height.

**2. What is drawn:**
- **Ground:** Grey-brown cobblestone paving across the whole lower half, with green moss patches. Lighter stone kerbs run along the base of the buildings.
- **Left (north-west side of the view):** A two-storey half-timbered house with a pale stone ground floor, blue-shuttered windows, and a thatched roof further back. A wooden cart, a stack of barrels, and a small heap of rubble sit near the ground.
- **Centre, near:** A low, crenellated stone wall with merlons runs across the lane, partly in front of the house. A dark stone pillar or post stands beside its right end.
- **Right, far:** A taller, plain grey stone wall runs diagonally away from the camera. It has a ledge along its base and a thin cap on top. A dark wooden post and rock pile sit at its foot.
- **Sky/other:** Smoke rises from a chimney at the top left.
- **Labels:** "Arnor Lane #104228" and "Exits: north, south, [west]" are drawn over the view. The minimap shows a label reading "The Gate of Hartwell" (not confirmed).

**3. What looks wrong against the request ("again, old city wall?"):**
- The crenellated wall in the centre is the likely "old city wall" piece. It seems to stand as a free-floating block in the lane rather than joining the building or the taller wall, so its placement is suspect.
- The dark pillar beside it appears to clip into the wall's edge.
- Also seen: the plain grey wall on the right and the crenellated wall look like different wall styles that do not meet cleanly. The west exit is shown in brackets, which may mean a closed door.

**4. Likely target:** Arnor Lane (104228), with the centre crenellated wall section most likely meant. Confidence: moderate. Only this one room was captured, so the wall's neighbours cannot be checked from the context.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1846.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## The user's decision, 2026-12-31

"Well, fix it then. Why are you asking me which to keep and which to remove." The fallback rule is fixed for all towns: nothing on the open Fornost market square; a low stone wall or fence at Arnor Lane and in Tharbad; a hedge in Bree; a low wall in its own style in Rivendell. Other sides with the same mistake get the same cure without asking.

## Independent review 2026-12-31 · a0c2933dfddd · acf89d0e8d8dd7374

- reviewer: acf89d0e8d8dd7374
- model: opus
- day: 2026-12-31
- sha: a0c2933dfddd
- verdict: land
- check: test_side_compose.py, test_side_pieces.py
- remaining: bake, then pictures of 104228 and 108502
- source: <storage>/topics/town-reports-1231/REVIEW-walls.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
