---
id: "MAPEDIT.1309"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1ed3d08669b50bd1f6a4bd40573a1081"
requested_at: "2026-11-28T12:00:09Z"
closed: "2026-12-02"
---

# MAPEDIT.1309 — oops, i did not notice this room. Lets squeeze it into the eastern part of the room, as a shelf. wes

## Request and captured context

```json
{
  "context": {
    "current_room": "8539",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8539"
  },
  "created_at": "2026-11-28T12:00:09Z",
  "description": "oops, i did not notice this room. Lets squeeze it into the eastern part of the room, as a shelf. western part of the room is then taken by the bridge. And everything below the bridge is then placed below and squeezed in the space freed previously, in previous tickets. Lets try this",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 186278,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 350.9,
      "looking_down_degrees": 47.1,
      "position": [
        6898.56,
        212.26,
        257.18
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "1ed3d08669b50bd1f6a4bd40573a1081",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -44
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
          -44,
          18.2201080322266
        ]
      },
      "key": "mume:9978883",
      "map_id": "8539",
      "mmapper_cell": [
        456,
        -44,
        0
      ],
      "name": "On a Mountain"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:00:17.132Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 351°, a few degrees west of north) from about 212 units high, tilted down about 47°. The viewed room is 8539, "On a Mountain", which is the only captured room, so the view is most likely centred on it.

**2. What is drawn:**
- **Centre-bottom (south of centre):** an orange-brown rectangular deck of planks, about 65×100 px on screen, sitting on flat sandy ground. It is the likely bridge. A thin yellow-orange line starts at its near end and runs diagonally up and to the right across the terrain toward the top edge.
- **Left (west) and centre:** tall grey rock ridges and peaks, with pale sandy ledges and small trees or bushes. A dark stone wall stands in the middle distance.
- **Right (east):** a large tan, striated cliff face with ledges, and a grassy green meadow below it at lower right.
- **Far top centre:** a reddish rock spire and two small teal pools.
- **Centre:** a small red-and-cyan marker, probably the player or a room icon, on a path near the middle.
- **Lower right:** a few dark props or boxes near the cliff foot, and scattered boulders across the sandy plain.

**3. What looks wrong against the request:**
- The request says the bridge takes the **western** part of the room. On screen the deck sits near the centre-bottom, only slightly left of centre. It is not clearly confined to the west side, so the western/eastern split is hard to confirm from the picture.
- The eastern part, where the shelf should go, is the tan striated cliff face. Placing a shelf there would mean building against a steep rock wall.
- The yellow line appears to float above the terrain, crossing ridges and slopes rather than following the ground. This may be a rope, a path marker, or an overlay line, and it is unclear whether it is part of the bridge.

**Also seen:** the deck ends abruptly at ground level with no visible supports or span, and the sandy plain beneath it shows faint grid-like seams.

**4. Likely target:** Room 8539, "On a Mountain" (key mume:9978883). I am fairly confident, since it is the only captured room. The bridge deck is the piece the request most likely refers to, and I am moderately sure of that. The eastern shelf space is the striated cliff area on the right. The "below the bridge" area is the sandy plain south of the deck. I cannot verify the other rooms the request mentions, because they are not in the context.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done, with MAPEDIT.1310. On a Mountain 8539 keeps the east half of its cell (456,-44) as a shelf; 8538 has the west half. The rooms below the bridge are in the cells freed earlier: Mountain River 8552 under the bridge, the stream 8553-8556 to the west, the landing 8557 at (453,-44). Height statements HS.692-694 (set at the stream's old place, about 20 over the bridge) are replaced by HS.771-775 (deck at least 3 over the water; the water falls west). RV.5 (rivers_hand.json, the roomless cell between 8555 and 8556 at the old place) is dropped. Undo: drop those lines, put HS.692-694 and RV.5 back.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1309.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
