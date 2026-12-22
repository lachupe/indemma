---
id: "MAPEDIT.1310"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0a812ae87c7fba2c73bfd29ffa1dafcf"
requested_at: "2026-11-28T12:01:29Z"
closed: "2026-12-02"
---

# MAPEDIT.1310 — ok, corrction. This is the room squeezed in with the 8539. On the left or right side. And this place

## Request and captured context

```json
{
  "context": {
    "current_room": "8538",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8538"
  },
  "created_at": "2026-11-28T12:01:29Z",
  "description": "ok, corrction. This is the room squeezed in with the 8539. On the left or right side. And this place here is where the bridge then comes, 1d from here is where the valley is placed and goes west.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 191938,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 350.9,
      "looking_down_degrees": 47.1,
      "position": [
        6898.56,
        202.23,
        279.18
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "0a812ae87c7fba2c73bfd29ffa1dafcf",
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
          16.1956520080566
        ]
      },
      "key": "mume:8844403",
      "map_id": "8538",
      "mmapper_cell": [
        456,
        -45,
        0
      ],
      "name": "Foot of a Mountain"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:01:36.593Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 351°) and tilts about 47° down. It stands high (y ≈ 202) above the valley. The only captured room is 8538 "Foot of a Mountain", and the orange tile at the bottom centre is most likely its viewed-room highlight.

**What is drawn:**
- **Centre, near:** A flat orange-brown rectangle (the highlighted tile), with a thin yellow line rising from its north edge up and to the right toward the top of the picture. This line may be a route or bridge marker, but it could also be an exit indicator. I cannot tell which from the picture.
- **Left (west):** Dark grey cliffs and steep rock walls. Between them runs a pale track or valley floor leading down-left, which may be the valley the request mentions.
- **Centre and north:** Grey rock ridges and pale sand terrain, with scattered boulders, a small stair-like cut in the rock left of centre, and a light-grey ledge beside the tile.
- **Right (east, far):** A tall brown striated cliff face, and beyond it a green grassy meadow patch.
- **Ground throughout:** Beige sand with white patches, faint light path lines crossing it, and small rocks and debris.
- **Figures and labels:** None clearly visible.

**What looks wrong against the request:**
- The request says the room squeezed in with 8539 is on the left or right side. Room 8539 is not in the captured context, so I cannot find it in the picture or confirm the side.
- The request says the bridge comes from this spot. The yellow line could be that bridge, but nothing in the picture clearly shows a bridge deck or span.
- The request says the valley is one day's travel away and runs west. The left side shows a valley, but the distance cannot be read from the picture.
- Also seen: the orange tile appears raised above the sand and cuts into the rock, so it may be a highlight overlay rather than floor.

**Likely target:** Room 8538 "Foot of a Mountain" (sure). The bridge or yellow line near it is a guess. Room 8539 cannot be identified from this capture.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. Foot of a Mountain 8538 is the west half of 8539's cell (456,-44). The bridge 8537 stands in 8538's old cell (456,-45), and the river 8552 is below it, running west. Undo: drop the 8538, 8537 and 8552 lines.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1310.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
