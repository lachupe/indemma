---
id: "MAPEDIT.1737"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a2808c36e642f14ff181796f70475ad"
requested_at: "2026-12-29T01:13:19Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1737 — and there the char is fully covered by non-trnsparent wall

## Request and captured context

```json
{
  "context": {
    "current_room": "17855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17855"
  },
  "created_at": "2026-12-29T01:13:19Z",
  "description": "and there the char is fully covered by non-trnsparent wall",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 188828,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 5,
      "looking_down_degrees": 39.8,
      "position": [
        3070.34,
        29.31,
        -324.74
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3a2808c36e642f14ff181796f70475ad",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          218,
          -13,
          1
        ]
      },
      "key": "mume:7298032",
      "map_id": "17855",
      "mmapper_cell": [
        220,
        -15,
        0
      ],
      "name": "The Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:13:26.252Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands south of the scene, looking almost due north (heading 5°, slightly east of north). It is tilted about 40° down and sits fairly high, roughly 29 units above ground. The viewed room is The Staircase (map id 17855), a tower-stair landing. The player's current room is the same.

**2. What is drawn:**
- **Foreground (near, south):** Large grey cobblestone ground filling the lower half of the picture.
- **Middle distance (north):** A low grey stone wall runs across the view with a dark brown wooden door set in its centre. The wall has a few small green shrubs along its top.
- **Beyond the wall:** A red-painted building with a small window high up and a pale doorway at ground level. Brown dirt or stain patches lie on the ground in front of it.
- **Right:** A tall dark grey stone wall or tower edge rises from the right side of the view.
- **Left:** A flat brown slab or wooden structure sits at the left edge, plus a small green bush on the ground.
- **Other:** A round yellow-brown object sits near the base of the red building. No figure or player character is visible. No labels are drawn in the 3D view.

**3. What looks wrong against the request:** The request says the character is fully covered by non-transparent wall. The picture shows no character at all in the centre of the view, so the character is probably hidden behind the tall dark wall on the right or the red building, but this cannot be confirmed from the image. The request also mentions "there", which points to a location not shown. The bug-report text box at the bottom is only partly readable.
- **Also seen:** The tall dark wall on the right has no clear opening in this view, and the stone wall in the middle has a door that sits flush with the wall face.

**4. Likely target:** The Staircase (map id 17855), the only captured room. Confidence is moderate, because the room is the viewed room but the exact wall covering the character cannot be identified from the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1737.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
