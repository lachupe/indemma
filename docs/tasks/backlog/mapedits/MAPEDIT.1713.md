---
id: "MAPEDIT.1713"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3e6bce04ee21df12a455a5f0b772ba94"
requested_at: "2026-12-29T00:52:19Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1713 — the walls disappear completelly in this case though. I mean the wall is there, but it disappears bec

## Request and captured context

```json
{
  "context": {
    "current_room": "11598",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11598"
  },
  "created_at": "2026-12-29T00:52:19Z",
  "description": "the walls disappear completelly in this case though. I mean the wall is there, but it disappears because it is in the way of camera",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161928,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 334.8,
      "looking_down_degrees": 14.3,
      "position": [
        2955.69,
        4.91,
        2543.22
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3e6bce04ee21df12a455a5f0b772ba94",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -192,
          -1
        ]
      },
      "key": "mume:430298",
      "map_id": "11598",
      "mmapper_cell": [
        215,
        -200,
        0
      ],
      "name": "Tharbad's West Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:52:25.636Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northwest (heading about 335°, so north is up and slightly left), tilted about 14° down, at low height. The viewed room is Tharbad's West Gate (map id 11598), which is also the current room. The 3D view shows an enclosed water-filled courtyard.

**What is drawn:**
- **Walls:** Pale sandstone block walls form a rectangular enclosure. The far (north/north-west) side has a tall wall with a wooden door set in its left section. The near-right (east/south-east) wall runs diagonally from mid-frame to the lower right and is drawn fully opaque. A shorter wall returns along the left-near side.
- **Water:** Dark teal water fills the enclosed floor and extends outward past the walls. Sunlight glints on the surface near the centre-bottom.
- **Ground outside:** Tan-brown earth surrounds the enclosure, with green shrubs and rocks at the left and lower right.
- **Props:** Several wall-mounted torches on the walls, a dark floating log or debris on the water (left-centre), and a standing torch at the right near-wall base.
- **Figure:** A small player figure stands in the water at the centre with a teal selection ring.
- **Labels:** The room title and a bug-report text box ("...t it disappears because it is in the way of camera") are overlaid; no room labels are drawn in the 3D scene.

**What looks wrong against the request:** The request says the walls vanish when they block the camera. In this frame the near-right wall (lower right, from about x 1370 to 1550) is fully solid and hides part of the courtyard, and no wall has disappeared or faded. The bug seems to be missing in this capture, or it occurs only at a different camera angle. The request does not say what the wall should look like instead, so the expected behaviour (fade, cut away, or outline) is not stated.

**Also seen:** Nothing clearly broken; no gaps or floating pieces are visible in the walls. The water extends beyond the wall edges onto the outer bank.

**Likely target:** Tharbad's West Gate (11598), specifically the near-right wall segment that occludes the player. Confidence is moderate, since the request is only partly readable and the picture does not show the disappearance.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1713.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
