---
id: "MAPEDIT.1533"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "566b1970ce34d629fbebe7853d9d3b7c"
requested_at: "2026-12-25T00:12:29Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
follows: "MAPEDIT.1477, MAPEDIT.345"
track: "House kit"
---

# MAPEDIT.1533 — We can keep it this way, but the dike is HUGE on this miniature and the north side, i.e. the hill is

## Request and captured context

```json
{
  "context": {
    "current_room": "117097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117097"
  },
  "created_at": "2026-12-25T00:12:29Z",
  "description": "We can keep it this way, but the dike is HUGE on this miniature and the north side, i.e. the hill is not connected as it should be",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 202646,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 29.4,
      "looking_down_degrees": 42.7,
      "position": [
        2980.38,
        22.38,
        704.52
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "566b1970ce34d629fbebe7853d9d3b7c",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -78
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
          212,
          -78,
          1.06233012676239
        ]
      },
      "key": "mume:9090033",
      "map_id": "117097",
      "mmapper_cell": [
        212,
        -78,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-25T00:12:41.342Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-east of the village and looks north-west (heading 29.4°, close to north-east on the map). It is high, looking down about 43°. The viewed and current room is Old East Road (map id 117097), but the view centres on the walled village of Bree, so the player is probably not standing in the frame's centre room.

**What is drawn:**
- **North (far, top of the view):** a tall, steep grey-brown rock or earth bank rises behind a row of hedges. It reads as a sloped wall and ends at a seam where the upper ground begins.
- **Centre:** a raised green plateau holds the village of Bree, with brown-roofed houses, dark dirt lanes, and a label "Bree" drawn above the houses.
- **Plateau edge:** a continuous ring of dark green bushes and hedges runs around the grass.
- **West (left):** a grey stone gate tower stands outside the plateau, beside a pale dirt road.
- **East (right):** a grey-brown stone block or bridge-like structure sits at the edge, and a pale road runs diagonally across the scene.
- **Ground below:** dark grey rock slopes surround the lower sides of the plateau.

**What looks wrong against the request:**
- The request says the north side, the hill, is not connected as it should be. In the picture, the north bank looks like a separate sloped wall that meets the plateau with a visible seam, not a continuous hill. This is my reading of the image, so treat it as a likely reading rather than certain.
- The request also says the dike is "HUGE" on this miniature. The north bank and the hedges around the plateau look very large compared with the village houses. I cannot measure this from the picture.
- Also seen: the grey rock slopes on the lower edges appear to be separate pieces, and the top-left area has a pale road crossing the bank.

**Likely target:** Old East Road (117097) is the only captured room, and the request most likely points at the north terrain bordering Bree (the viewed room's surroundings). Confidence is moderate, because the context captures only this one room.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1533.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## House kit 2026-12-25

Assigned to House kit. In work on feat/city-miniatures-1224.
