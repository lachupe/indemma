---
id: "MAPEDIT.1304"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "83cca9761401f36e9e50ddf20e11f7e7"
requested_at: "2026-11-28T11:47:35Z"
closed: "2026-12-02"
---

# MAPEDIT.1304 — I'd squeeze this room into the southern to make place for the water and the ridge here

## Request and captured context

```json
{
  "context": {
    "current_room": "8545",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8545"
  },
  "created_at": "2026-11-28T11:47:35Z",
  "description": "I'd squeeze this room into the southern to make place for the water and the ridge here",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 175094,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 64.1,
      "position": [
        6863.18,
        123.68,
        198.21
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "83cca9761401f36e9e50ddf20e11f7e7",
  "rooms": [
    {
      "authored": {
        "centre": [
          455,
          -46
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
          455,
          -46,
          18.3288040161133
        ]
      },
      "key": "mume:11828195",
      "map_id": "8545",
      "mmapper_cell": [
        455,
        -46,
        0
      ],
      "name": "On the Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:47:41.806Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 2.4°) and tilts down 64° from a height of about 124 units. The viewed room is 8545 "On the Ridge", the only captured room, so the request most likely concerns it. Its display position (455, -46) does not match the camera position, so the room is identified from the context, not from the view geometry.

**What is drawn:**
- **Ground:** Mostly pale sandy-tan and grey stony ground with scattered pebbles. A flat open area fills the centre.
- **Ridge:** A long dark grey rock band runs diagonally from lower-left toward upper-centre, with jagged, spiky triangular edges. A second jagged rock ridge runs along the top-centre.
- **Cave:** A small dark arched opening sits left of centre, near the middle of the view.
- **Cliff:** A tall grey cliff wall runs north-south on the right, beside the central open ground.
- **Bridge:** An orange-brown wooden deck with side rails spans the right-centre, running north-south. A thin yellow line runs from the top edge down to it.
- **Props:** Mossy boulders are scattered around the lower-left and lower-right.
- **Figure:** A small cyan ring with a figure marks the player near the centre.
- **Water:** None visible.

**What looks wrong against the request:**
- The request asks for room 8545 to be squeezed southward to make room for water and a ridge. The picture shows no water, so the water is either missing or not captured. The bridge deck sits where the water would be, which suggests the bridge may be standing in for it (guess).
- The bridge deck is large and sits over the south-east area, which may conflict with the room boundary (guess).

**Also seen:**
- Several small yellow arrows float over the ground (top-centre, upper-left, centre-right, far right, and left edge). They appear to be exit markers.
- The yellow line from the camera to the bridge looks like a stray pointer.

**Which room:** 8545 "On the Ridge". Confidence is high, since it is the only captured room and the viewed room. The specific piece (the bridge or the ridge band) is a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. On the Ridge 8545 is the north half of On a Steep Slope 8543's cell (455,-47); 8543 keeps the south half. Its old cell (455,-46) holds the ridge (MAPEDIT.1307). Undo: drop the 8543 and 8545 lines.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1304.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
