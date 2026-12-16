---
id: "MAPEDIT.1376"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de88c9c02e80a2a817a718cd22a18c42"
requested_at: "2026-12-08T20:48:59Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 1fdaf72867e8fd40 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1376 — the char lands in a bad spot after coming from down. Also the ladder is not attached to the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "8537",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8537"
  },
  "created_at": "2026-12-08T20:48:59Z",
  "description": "the char lands in a bad spot after coming from down. Also the ladder is not attached to the bridge",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 220630,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.2,
      "looking_down_degrees": 65,
      "position": [
        6877.6,
        109.28,
        172.14
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "de88c9c02e80a2a817a718cd22a18c42",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -45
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
          456,
          -45,
          16.5896739959717
        ]
      },
      "key": "mume:15250635",
      "map_id": "8537",
      "mmapper_cell": [
        456,
        -46,
        0
      ],
      "name": "A Creaking Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:49:05.878Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks north (heading 355°) from high above, tilted 65° down, so the scene reads almost top-down. The player is most likely in room 8537, "A Creaking Bridge", which is the viewed room.

2. **What is drawn:**
   - **Bridge:** A long brown wooden deck runs north-south down the centre-right of the picture. Its planks are horizontal in the image. Dark posts or chain-like railings line the west edge (about x 830–855) and the east edge (about x 1080).
   - **Ladder:** A pale, rope-like ladder runs roughly north-south at about x 740–780, y 490–690. It lies on the rock face west of the bridge, not on the deck.
   - **Cyan ring:** A small cyan ring sits at the bridge's west edge near (830, 530), with a small dark rock beside it.
   - **Boulder:** A pale grey stone sits on the planks near the north-east (about 1048, 450).
   - **Surroundings:** Grey-brown cliffs fill the west and north. A dark green lake lies to the south-west. A wooden hut stands on the upper left (about 210, 430). A dirt path runs along the east side.

3. **What looks wrong against the request:**
   - **Ladder:** It is not attached to the bridge. It floats about 80–100 px west of the west railing, against the cliff, so it does not touch the deck it should serve.
   - **Landing spot:** The request says the character lands badly after coming down. The cyan ring at the bridge's west edge may mark the arrival point, which would be next to the railing and the rock. This is a guess.
   - **Also seen:** The grey boulder sits on top of the deck planks, which may be a misplaced prop.

4. **Likely pieces:** Room 8537 "A Creaking Bridge" (map id 8537) is the room the request points at. I am fairly sure about the ladder placement, since it is clearly detached. I am less sure about the landing spot, which rests only on the cyan ring.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1376.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
