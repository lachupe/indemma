---
id: "MAPEDIT.1429"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9c715bf12cc1d82398dfc6ba6f027133"
requested_at: "2026-12-11T12:17:05Z"
landed: "2e79e0e140bb 2026-12-12"
asked_user: "2026-12-16 2e79e0e140bb c81dc9b7f0b538b7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1429 — what is this block to the west before curtain?

## Request and captured context

```json
{
  "context": {
    "current_room": "5617",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5617"
  },
  "created_at": "2026-12-11T12:17:05Z",
  "description": "what is this block to the west before curtain?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 48520,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 297.7,
      "looking_down_degrees": -7.1,
      "position": [
        4864,
        1.14,
        483
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "9c715bf12cc1d82398dfc6ba6f027133",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -65,
          0
        ]
      },
      "key": "mume:1934200",
      "map_id": "5617",
      "mmapper_cell": [
        330,
        -65,
        0
      ],
      "name": "The Priest's Study"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:17:11.579Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (4864, 1.14, 483) in the-last-bridge-fortress, looking west-northwest (heading 297.7°, between west and northwest), slightly down (-7.1°), with a 72° field of view. The player is inside The Priest's Study (5617), the viewed room.

**What is drawn:**
- **Ground:** Large tan-grey flagstones with dark mortar lines, lit warmly from the front and fading into shadow toward the far wall.
- **Far wall:** Beige stone blocks with a horizontal band of darker stone courses at about shoulder height. A dark blue-grey curtain hangs in a recessed opening in the centre, reaching from the floor to about two-thirds of the wall height.
- **The block:** A tall, free-standing, flat-shaded orange-brown box stands on the floor in front of the curtain, roughly centred, a little left of the view's middle. It is untextured, has a slightly stepped top edge, and reaches up to about the curtain's top. Its base sits on the flagstones.
- **Left wall, near:** A dark wooden rack or frame with horizontal rails.
- **Right, far:** A low dark wooden cabinet with shelves and small jars or bottles.
- **Right, near:** A taller dark wooden cabinet with glass-fronted shelves holding bottles.
- **Right corner:** A stone pillar or wall jamb where the walls meet.
- **Ceiling:** Dark, nearly black, with no visible light fittings.

**What looks wrong against the request:**
- The request asks about "this block to the west before curtain." The orange block is the only object in front of the curtain, so this is the piece in question. It looks like a plain placeholder: flat colour, no wood or stone texture, and no visible shadow on the floor, unlike the furniture.
- **Also seen:** The curtain's top edge sits a little above the block's top, and the block's stepped top may be a z-fighting or overlap artefact. The cabinets and rack use detailed textures, so the block looks out of place stylistically.

**Likely target:** The Priest's Study (5617, key mume:1934200). It is the only captured room, and the block sits within it. I am fairly confident (about 80%) that this is the object the request means. Whether it is a crate, chest, or wall-mounted piece is a guess; the picture does not show its function.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1429.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
