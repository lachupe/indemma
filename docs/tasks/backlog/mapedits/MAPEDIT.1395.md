---
id: "MAPEDIT.1395"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "56559874bbad36afed1f97ce5ed918ad"
requested_at: "2026-12-08T21:33:31Z"
closed: "2026-12-12"
---

# MAPEDIT.1395 — not bad entrance! though a bit square on the edges, but looks ok. The wall it is at looks silly. Rem

## Request and captured context

```json
{
  "context": {
    "current_room": "11595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11595"
  },
  "created_at": "2026-12-08T21:33:31Z",
  "description": "not bad entrance! though a bit square on the edges, but looks ok. The wall it is at looks silly. Remind me/us to work on the instances terrain",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 117262,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 71.3,
      "looking_down_degrees": 14.3,
      "position": [
        2962.58,
        4.03,
        2518.96
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "56559874bbad36afed1f97ce5ed918ad",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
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
          213,
          -192,
          -1
        ]
      },
      "key": "mume:1187936",
      "map_id": "11595",
      "mmapper_cell": [
        218,
        -200,
        0
      ],
      "name": "Under the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:33:37.014Z"
  }
}
```

## What the picture shows

**View:** The camera stands low (height about 4) at heading 71.3°, roughly east-north-east, and looks down about 14°. The viewed room is 11595 "Under the Bridge", which is the captured room the view is centred on.

**What is drawn:**
- **Left (north side of view):** a tall cream/white wall of vertical panels with dark bases and seams, running into the distance. Below it, an orange-brown earth-coloured ground strip.
- **Centre-left:** a grey rock outcrop with a dark arched opening, and a small figure on the cobbles.
- **Centre:** grey-tan cobbled pavement, with a dark shadow on its right.
- **Midground right:** a teal water channel with a wooden plank dock and a barrel or crate on it. Boulders and grass tufts line the water's edge.
- **Foreground:** a large teal water area at the bottom.
- **Right (south side of view):** a dark blue-grey sheer wall topped by a white railing, with grey pavement beyond.
- **Background:** dark brown shingled roofs and cream walls, with a stone tower far right.
- **Labels:** town names drawn in the sky and over the roofs (Rivendell, Tharbad, Moria, Lothlorien, The Anduin, Caradhras, The Misty Mountains, Mirkwood, Fangorn). These are region labels, not rooms.

**What looks wrong against the request:**
- **The wall ("looks silly"):** the cream left-hand wall is a flat slab with hard vertical seams and dark drip-like marks. Its base overhangs the orange ground, so it reads as a floating panel.
- **Square edges:** the pillars and wall corners, including the pillar tops near the centre, are sharp right-angled blocks, which matches the "a bit square on the edges" comment.
- **Also seen:** the orange ground is a flat slab with a hard edge. A pale translucent panel sits near the left wall. The dark right-hand wall is a sheer block with no transition to the pavement.

**Likely target:** room 11595 "Under the Bridge" (map id 11595). I am fairly confident, since it is the viewed room and the display position matches Tharbad. The "wall" most likely means the cream left-hand panel wall, which is a guess.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1395.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 11595 "Under the Bridge" (Tharbad, WATER, data/map/rooms/011.txt): hidden door north ("crack") to 113524 A Dark Tunnel, down to 11600.
- The player liked the entrance, found it a bit square at the edges, and the wall it sits in silly, and asked to be reminded to work on the instance terrain.
- FEAT.231 (open) is that work: every instance gets its own ground and water from the bake, with terraced earth and rock faces. A one-line note was added there pointing at this ticket. Same room: MAPEDIT.1394 and MAPEDIT.1415 (needs-verification).
- No picture checked by me beyond the intake text.
