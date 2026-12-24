---
id: "MAPEDIT.1329"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b32248106ed45bc1e117e55a7127779e"
requested_at: "2026-12-01T20:36:07Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "c76365e9742572065091e0db391ead2756edfb8bae811fe1bd813562883a5a42", "cameras": ["3975|2878.19:16.57:-359.52:357.2:32.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-player.png", "<keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: ruin props are visible around room 3975 on all sides of the player: broken columns and fallen drums, rubble heaps, slab piles, low wall and foundation stubs, and a stone ring/foundation (3975-close, 3975-player, 3975-play-north, 3975-play-south)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1329 — there could be more ruins

## Request and captured context

```json
{
  "context": {
    "current_room": "3975",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3975"
  },
  "created_at": "2026-12-01T20:36:07Z",
  "description": "there could be more ruins",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 110170,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.2,
      "looking_down_degrees": 32.9,
      "position": [
        2878.19,
        16.57,
        -359.52
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b32248106ed45bc1e117e55a7127779e",
  "rooms": [
    {
      "authored": {
        "centre": [
          206,
          -11
        ],
        "frame": "space:a-space-in-fornost-1",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-space-in-fornost-1",
        "position": [
          206,
          -11,
          0
        ]
      },
      "key": "mume:5773815",
      "map_id": "3975",
      "mmapper_cell": [
        206,
        -11,
        0
      ],
      "name": "Ruined Barracks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:36:13.969Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 357.2°) from high above, tilted about 33° down, with a 40° field of view. The viewed room is 3975 "Ruined Barracks", but the camera position (2878, −359) does not match the room's display position (206, −11), so the link between the picture and that room is inferred from the context, not confirmed by the picture.

**What is drawn:**
- **Ground:** A large, flat, pale olive-green grass plain fills the centre. Its edges fall off to darker green on the east and south.
- **Centre-north:** A tall, broken stone pillar with a horizontal block across its top, plus a shorter dark stone column to its left and a small heap of dark rubble nearby. A player figure stands in the open centre-south of these, with a cyan selection ring under it.
- **Centre-north, behind the pillars:** A large dark-green tree overlaps the pillars.
- **Left (west):** A wide dirt road curves down the left side and along the top (north) edge. A stacked dark stone block sits near the road's east edge.
- **Bottom-left (south-west):** A grey stone monument with a small pale box or cart-like object beside it.
- **Edges:** Trees and bushes line the south and east sides. Pale boulders sit at the north-east. A low stone wall with a brown dirt patch is at the far top-left, outside the plain.

**What looks wrong against the request:** The request says "there could be more ruins". The picture already shows several ruin pieces in this room (the broken pillars, the dark stone column, the rubble, the grey monument and the stacked blocks). Nothing clearly fails the request. If the player wants additional ruins, they would most likely be added on the open grass to the south and east of the pillars.

**Also seen:** Dashed white lines cross the ground (left diagonal and bottom edge), probably room or grid borders. Dark dotted shadow patches sit on the grass south-centre. The grey monument and stacked blocks may be standing very close to the road edge.

**Likely target:** Room 3975, Ruined Barracks (map id 3975, key mume:5773815). Confidence is moderate: it is the viewed room in the context, and the ruins match its name, but the camera position does not line up with it.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 3975 "Ruined Barracks" (Fornost, FIELD, data/map/rooms/003.txt): "very little left of this old building ... virtually destroyed" by Angmar's orcs; one exit west to 3976.
- The intake picture already shows a broken pillar with a lintel block, a dark column and rubble, but on a bare grass plain. FIX.797 lists this request as REQ-07 (3975): "a plain request for props".
- Reply: agreed, the words promise a destroyed building and the plain is mostly bare.

### Remaining task

Add 3 to 5 ruin props to 3975 by hand line (curator style: foundation stubs and a broken wall run, rubble heaps from data/props registry kinds), then capture to check it is not cluttered.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-player.png
- <keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1329/2026-12-24-3975-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
