---
id: "MAPEDIT.1490"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a679c047ed6a23bdc6e6405307d6832"
requested_at: "2026-12-19T23:38:06Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
---

# MAPEDIT.1490 — I was promised narrow street, like in the POC

## Request and captured context

```json
{
  "context": {
    "current_room": "117075",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117075"
  },
  "created_at": "2026-12-19T23:38:06Z",
  "description": "I was promised narrow street, like in the POC",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 185260,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.8,
      "looking_down_degrees": 36.8,
      "position": [
        3502.17,
        51.18,
        1316.57
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "3a679c047ed6a23bdc6e6405307d6832",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -113
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -113,
          0.0869565233588219
        ]
      },
      "key": "mume:10599315",
      "map_id": "117075",
      "mmapper_cell": [
        244,
        -113,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:38:12.552Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and to the south, looking north-northwest (heading 347.8°, nearly north) and tilted down about 37°. It looks down onto the village centre. The viewed room is Old East Road (117075), roughly at the middle of the picture.

**What is drawn:**
- **Ground:** A wide, pale sand-coloured open road runs north-south through the centre, with darker wheel-rut tracks on it. A second, dirt-brown road runs east-west along the bottom right. Grey cobbles cover the left (west) and upper-left areas. Green grass lies to the right (east) and top right, with a low hedge in the upper right.
- **Central road-side:** A translucent, pale-blue glassy block with a pyramid-like roof stands on the east side of the north-south road, in the middle of the picture.
- **Buildings:** Thatched, timber-frame houses on both sides. A long blue-and-brown half-timbered building runs along the top. A yellow and white house stands on the west side of the road, and a dark timber house with a chimney is in the lower left.
- **Props and figures:** A fountain at the top centre, lamp posts, a small figure on the road in the centre, a figure with a cart or animal at lower centre, and a stone-based tower house with a red door on the far right.
- **Labels:** None are visible.

**What looks wrong against the request:**
- The request asks for a *narrow street*. The north-south road here is wide, several room widths across, with open sand on both sides. Nothing in the picture shows the narrow street promised, so this is the likely complaint. The request does not say which part to narrow.
- The translucent blue pyramid-roofed block sits on the road edge and looks like a ghost or overlay volume, not a finished building. It may be a placeholder or a marker.

**Also seen:** Grey slab edges appear at the base of several buildings and along the grass boundary. The lower-left house and brown roofed structure overlap the frame edge, and the pale, flat road surface shows no walls to close it in.

**Likely target:** Old East Road (117075, mume:10599315), the viewed and current room. I am fairly confident (around 70%) because the picture centres on it and the road is what the request concerns. Adjacent rooms may also be involved, which I cannot confirm from the picture.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1490.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
