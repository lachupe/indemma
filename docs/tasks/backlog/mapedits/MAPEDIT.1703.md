---
id: "MAPEDIT.1703"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5a2306a209d4b36e2977ae47c41c8199"
requested_at: "2026-12-29T00:45:27Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1702"
---

# MAPEDIT.1703 — i mean the ground is broken

## Request and captured context

```json
{
  "context": {
    "current_room": "93651",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93651"
  },
  "created_at": "2026-12-29T00:45:27Z",
  "description": "i mean the ground is broken",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 150374,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 335.9,
      "looking_down_degrees": 49,
      "position": [
        3553.11,
        19.39,
        2205.42
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5a2306a209d4b36e2977ae47c41c8199",
  "rooms": [
    {
      "authored": {
        "centre": [
          247.8125,
          -172
        ],
        "frame": "",
        "size": [
          0.625,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -172,
          0.456021726131439
        ]
      },
      "key": "mume:7600984",
      "map_id": "93651",
      "mmapper_cell": [
        234,
        -182,
        0
      ],
      "name": "Inside a Small Stone Building"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:45:33.545Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north-northwest (heading 336°) from a height of about 19 units, tilted 49° down, with a 40° field of view. The viewed and current room is "Inside a Small Stone Building" (map id 93651). The player stands inside it, near the floor where the "pegs" label is.

**2. What is drawn:**
- **Ground:** The room floor is a flat tan/beige stone surface in the centre and lower right. Its tiles look slightly lighter than the grey-blue cobbles outside the building at top left and top right.
- **Floor marks:** A dark reddish-brown rectangle sits near the centre of the floor, below the "pegs" label. A small down-arrow lies just beside it, matching the "[down]" exit.
- **West wall:** A tall stone wall runs along the left side of the view, with a heavy brown wooden door in it. This matches the description's western door.
- **Far wall:** A large crenellated town wall with merlons runs across the top middle, behind the room. It is a separate structure, not the room's own wall.
- **Right side:** A pale stone edge or slab rises along the right of the view.
- **Figure:** A small character silhouette stands on the floor at lower centre.
- **Labels:** "pegs" is drawn in the 3D view, with a diamond marker.

**3. What looks wrong against the request ("the ground is broken"):**
- **Floor seam:** A dark diagonal seam runs across the room floor near the centre, between the tan area and the lower-right tiles. The two surfaces seem to sit at different heights, so the floor looks stepped or split.
- **Dark rectangle:** The reddish-brown rectangle near "pegs" looks like a separate tile or hole rather than part of the floor.
- **Also seen:** The grey pale slab on the right and the dark shadowed block at lower left look like misaligned pieces.

**4. Likely target:** The room 93651 ("Inside a Small Stone Building") is the most likely subject, since it is the only captured room and the request is about the floor. I am fairly confident (about 75%) that the broken piece is the floor seam and dark rectangle near the "pegs" exit. I cannot tell from the picture whether the floor is meant to be one level.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1703.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1702

The user's second line on the same floor
