---
id: "MAPEDIT.1368"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c44d4f21e21672afb0afb6f83fb0064b"
requested_at: "2026-12-05T01:26:00Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "4518dfa2bfc0f00129e87978273869e9008d2ea3854ecb15e66a5192c8be5318", "cameras": ["6807|5727.68:202.81:647.69:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-player.png", "<keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the river now runs continuously north from the south pool up the new channel and under the stone bridge at the top into the dark northern river, as shown in 6807-player, 6807-play-north and the top-down 6807-overview. The eye-level 6807-side-north view looks at the near bank's grass and trees, while the connected river north is shown in the play, player and overview views."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1368 — the river north did not connect

## Request and captured context

```json
{
  "context": {
    "current_room": "6807",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6807"
  },
  "created_at": "2026-12-05T01:26:00Z",
  "description": "the river north did not connect",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 190576,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        5727.68,
        202.81,
        647.69
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "c44d4f21e21672afb0afb6f83fb0064b",
  "rooms": [
    {
      "authored": {
        "centre": [
          384,
          -64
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
          384,
          -64,
          2.81334924697876
        ]
      },
      "key": "mume:8811381",
      "map_id": "6807",
      "mmapper_cell": [
        384,
        -64,
        0
      ],
      "name": "Flat Bruinen Moor"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:26:07.835Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks straight north (heading 0) from high above, tilted about 46° down, so the top of the picture is far north and the bottom is nearer the camera. The viewed room is 6807, "Flat Bruinen Moor", which the context places at display (384, -64). The picture does not label it, so the room's position in the view is a guess: most likely the flat grassy plot near the centre, where the view's midpoint falls.

**2. What is drawn:**
- **North (top):** broad flat green grassland with dark-green tree clusters, and a long dark-green tree line running diagonally from upper centre toward the centre-left. Sandy and tan tracks and patches sit in the top-right corner.
- **Centre:** a grassy plot with pale snow-like patches, bordered on the north by a tree line and on the west and east by water.
- **West/left:** grey rocky cliffs and stone walls, with a sandy path winding through forest.
- **South (bottom):** a dark water channel runs south from the plot's west side, bends under a pale stone bridge or ford, and continues south as a wide dark pool. Tan, speckled ground with snow patches fills the lower centre and right.
- **East (right):** a second dark water channel runs west from the far right, then turns south beside the plot.
- Trees, shrubs and hedgerows edge most of the water.

**3. What looks wrong against the request:** The request says the river to the north did not connect. The picture shows water to the west and east of the viewed plot, but no clear water channel north of it. The dark tree line sits where a river could be, so the river may be drawn as a ford or missing water rather than as a continuous channel. This is a guess from the image.

Also seen: the channels end in abrupt, squared-off dark edges, and the pool at the bottom centre appears to stop without a clear outflow.

**4. Likely pieces:** Room 6807 "Flat Bruinen Moor" and the water cells on its north side. I am moderately sure of the room, but low confidence on which water cells the request means, since only one room was captured.

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1368.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-player.png
- <keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1368/2026-12-24-6807-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
