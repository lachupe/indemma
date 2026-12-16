---
id: "MAPEDIT.1439"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "01fcaf639e65d297525bf2442ed5fed5"
requested_at: "2026-12-10T23:37:52Z"
landed: "505731bca024 2026-12-13"
asked_user: "2026-12-16 505731bca024 e85acfa755cba621 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1439 — cannot drag torch to mobs

## Request and captured context

```json
{
  "context": {
    "current_room": "119803",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119803"
  },
  "created_at": "2026-12-10T23:37:52Z",
  "description": "cannot drag torch to mobs",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 74380,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3120,
        21.39,
        -408.9
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "01fcaf639e65d297525bf2442ed5fed5",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -8
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -8,
          0
        ]
      },
      "key": "mume:7690034",
      "map_id": "119803",
      "mmapper_cell": [
        221,
        -8,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T11:43:14.258Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks north (heading 0), tilted about 46° down, with a 40° field of view. It is high above the ground at height 21.4. The viewed and current room is Market Square (map id 119803, key mume:7690034), a town square that is lit dimly.

2. **What is drawn:**
   - **Ground:** Grey cobblestone paving fills almost the whole view and is lit by a warm glow near the centre.
   - **Centre and north:** A cyan ring marks the player's own figure, just south of centre. Three figures stand north-east of it, with labels "Merchant", "Scholar" and "Merchant Scholar". A "Servant" stands further north, near the middle.
   - **Props:** Dark poles or lamp posts are scattered across the square. A dark stone block stands on the left-centre. A dark rectangular plate sits right of centre, and a small object with an orange glow sits lower right.
   - **Edges:** Pale stone walls or pillars appear at the top-left, lower-left and lower-right. A paved strip runs north-south along the bottom centre. A brown wooden surface fills the lower-right corner.
   - **Figure:** Dark pale shape at lower-left (a stone or frame structure), not clearly a figure.

3. **What looks wrong against the request:** The request says a torch cannot be dragged onto mobs. No torch is visible in the picture, either held by the player's figure or lying on the ground. The mobs stand several tiles north-east and north of the player, so the drag target is not clearly reachable from this view. Nothing in the picture shows the drag itself.
   - **Also seen:** The wooden corner and the pale walls look like they overlap the paving at the edges. The dark plate and the stone block look like overlapping props, not clear geometry.

4. **Likely pieces:** The request most likely concerns Market Square (119803), the viewed room. Confidence is high that this is the room involved. Confidence is low that the map geometry causes the problem; the issue more likely lies in the drag interaction or in the torch not being held. That is a guess from a single screenshot.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1439.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
