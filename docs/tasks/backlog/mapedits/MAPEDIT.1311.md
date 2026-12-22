---
id: "MAPEDIT.1311"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "78e635a8d69387c0bf2b4f80cc43b44e"
requested_at: "2026-11-28T12:03:49Z"
closed: "2026-12-02"
---

# MAPEDIT.1311 — add this room to the insance 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "8594",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8594"
  },
  "created_at": "2026-11-28T12:03:49Z",
  "description": "add this room to the insance 1n",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 153300,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        6816,
        177.83,
        187.4
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "78e635a8d69387c0bf2b4f80cc43b44e",
  "rooms": [
    {
      "authored": {
        "centre": [
          452,
          -43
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
          452,
          -43,
          24.7010860443115
        ]
      },
      "key": "mume:4037107",
      "map_id": "8594",
      "mmapper_cell": [
        452,
        -43,
        0
      ],
      "name": "On the Edge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:03:56.393Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) from high above, tilted down about 46°, with a 40° field of view. The viewed room is 8594 "On the Edge", which the context gives at display position (452, -43). The camera's position (6816, 177.8, 187.4) is far from that point, so the room's location in the view is uncertain.

**What is drawn:**
- **Centre:** A small cyan arrow marks a spot on a grey-white slope. This is the most likely position of the viewed room, though it is a guess.
- **Centre and south of the arrow:** Grey ground with tan dirt patches and scattered brown boulders. A dirt path curves up from the bottom edge toward the centre. Dark conifer-like shapes stand in a column just below the arrow.
- **Centre-right:** A steep white-grey peak rises above the slope. Small dark blue-grey figures or markers sit on its lower flank.
- **Left:** Dark grey cliffs and snow patches in the upper-left corner.
- **Top-right, north and far:** A rust-coloured rock spire with a small wooden hut at its base and dark green water (a pool or lake) beside it.
- **Right:** Grey cliff faces with ledges and some tan patches.

**What looks wrong against the request:** The request asks to add the room to "the insance 1n". The picture has no labels, exits, walls or doors, so I cannot check that name or the exit from the image. The camera is not near room 8594's display position, so it is unclear whether the arrow marks that room.

**Also seen:** Stretched and smeared textures on the cliff faces, angular shadow artifacts on the left slope, and the rock spire on the right looks flat-sided.

**Likely target:** Room 8594 "On the Edge" (map id 8594, key mume:4037107), since it is the viewed and current room. I am moderately confident about the room id from the context. I am low-to-moderately confident that the cyan arrow marks it, since the display coordinates do not match the camera position.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. On the Edge 8594 is in the Zaugurz Outpost instance, on its storey just south of Bottom of a Crack 8595 (way north, meets). The crack's portal (8594 north) is inside now and dropped; the Outpost keeps its front (8604 east). 8594's one-way climb down to Deep Valley 8582 leaves the instance. Undo: drop the 8594 line and the space line.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1311.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
