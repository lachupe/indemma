---
id: "MAPEDIT.1305"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3ff9536a1b72b86cf7f74064efca6331"
requested_at: "2026-11-28T11:50:50Z"
closed: "2026-12-02"
---

# MAPEDIT.1305 — actually place this room 1n, and the bridge (southern room) too! East of the bridge should probably 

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
  "created_at": "2026-11-28T11:50:50Z",
  "description": "actually place this room 1n, and the bridge (southern room) too! East of the bridge should probably be a cliff, I cannot get it from the descriptions",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 183376,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 61.8,
      "position": [
        6877.72,
        175.45,
        216.56
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "3ff9536a1b72b86cf7f74064efca6331",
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
    "received_at": "2026-11-28T11:50:56.852Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks almost straight north (heading about 2°), tilted about 62° down from a high point. The view is top-down-oblique, with north at the top of the image. The viewed and current room is 8538, "Foot of a Mountain". It is the orange-floored tile at bottom centre, slightly below the middle.

2. **What is drawn:**
   - **Viewed room (8538):** a flat orange tile, about 70 px wide, with a thin yellow line running from its centre up and slightly right toward the top of the frame. The line looks like a selection or pointer marker, not terrain.
   - **North of the tile:** a narrow tan path climbs between grey rock masses. Further north is a tall, dark, ridge-like rock column with a dark stripe.
   - **West and north-west:** large grey and dark cliffs. A stone span or ledge runs diagonally from about (300, 520) to (450, 470), with stepped ramps or stairs on either side. This could be a bridge, but it is not directly south of the tile.
   - **East of the tile:** a light grey ledge touches the tile's right edge, then a dark grey cliff face and rock slope drop away toward the bottom right.
   - **South of the tile:** the bottom of the frame is cut off. A short grey strip sits at the bottom edge.
   - **Far east:** open tan ground with grey-white patches, green grass and scattered boulders.
   - **Props:** scattered boulders, shrubs and small markers across the ground. No figures or readable labels.

3. **Against the request:** The request says the east side of the southern bridge room should be cliff. The picture cannot confirm this, because the bridge room is not visible; the nearest candidate is the grey strip east of the tile, at about (775–830, 580–600). The request also asks for the room north of the tile ("1n") to be placed. Its ground is not clearly separated from the surrounding rock in the picture. Also seen: the tile's walls and surroundings blend into the terrain, and the yellow pointer line overlaps the tile.

4. **Likely targets:** Room 8538 (Foot of a Mountain) is the only captured room, and it is the viewed room, so I am confident it is the anchor. The "1n" room and the southern bridge room are not in the context, so I cannot give their names or ids. The bridge-like span at the left is a guess at the bridge, with low confidence.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done as corrected by MAPEDIT.1310. The bridge 8537 is one cell north, at (456,-45) (8538's old cell). Foot of a Mountain 8538 went north, squeezed with 8539 (MAPEDIT.1310). East of the bridge is a cliff: sides_hand line mapedit-1305-bridge-east-cliff (8537 east). Pebbled Path 8536 is drawn two cells long (456,-47..-46) so that its way north meets the bridge. Undo: drop the 8537 and 8536 lines and the side line.

## The user's answer (2026-11-29)

The user, of the east side under the bridge: "Drop some bulky boulder here, it must be clear, that there is no way east from under the bridge and back."

No rising cliff and no height edit east of the bridge. The hand line mapedit-1305-bridge-east-cliff (8537 east) is removed: the deck's parapet holds that side (it laid no piece) and the boulder replaces it. A new line mapedit-1305-gorge-east-boulder closes Mountain River 8552 east, the east end of the gorge under the deck, with the bulkiest rock kind (mountain: crag pieces, 2.2 wide and 2.6 tall) instead of the gorge line's boulder field; 8552 east left mapedit-322-mountain-stream-gorge. 8552 is no bridge, so the parapet guard does not refuse it. Check in the pictures that the crag stands at the gorge's end at the water, not only up on the rim (the trial's boulder field there stood at 68-74, on the land east).

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1305.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
