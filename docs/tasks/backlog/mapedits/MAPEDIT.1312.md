---
id: "MAPEDIT.1312"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b5a415b29c72b094ed4a5ec58273579a"
requested_at: "2026-11-28T12:14:21Z"
closed: "2026-12-02"
---

# MAPEDIT.1312 — Ok, try to do the rest of the tickets first, then look for better layout for the under the bridge.

## Request and captured context

```json
{
  "context": {
    "current_room": "8552",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8552"
  },
  "created_at": "2026-11-28T12:14:21Z",
  "description": "Ok, try to do the rest of the tickets first, then look for better layout for the under the bridge.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 132514,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.5,
      "looking_down_degrees": 62.7,
      "position": [
        6917.37,
        269.59,
        136.04
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b5a415b29c72b094ed4a5ec58273579a",
  "rooms": [
    {
      "authored": {
        "centre": [
          458,
          -38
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
          458,
          -38,
          21.331521987915
        ]
      },
      "key": "mume:7370051",
      "map_id": "8552",
      "mmapper_cell": [
        458,
        -38,
        0
      ],
      "name": "Mountain River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:14:33.315Z"
  }
}
```

## What the picture shows

**View:** The camera is nearly due north (heading 356.5°), looking down about 63° from roughly 270 units up. The viewed room is 8552 "Mountain River" (display position 458, -38, 21.3). The captured camera position is far from that room's display position, so I can't confirm from the picture alone that the view is centred on it. Assuming it is, the room sits at the middle of the image, on the dark water.

**What is drawn:**
- **North (top, far):** Tall dark grey mountain slopes with rough, streaked texture, filling the top and top-left.
- **East (right):** Pale green grassland with a few darker green patches and orange-brown dirt streaks. A grey rock outcrop rises on the right edge.
- **Centre:** A dark teal water body runs east-west, with a pale grey stone bank along its south side. It looks like a flat pool or river, not a channel under a span.
- **West of the water (left-centre):** Tan, sandy ground patches and a small brown-orange structure, possibly a hut or crate (guess). An orange-brown sloped rock sits just south-west of the water.
- **South (bottom):** Light grey rock and tan terraced ground at bottom right. Dark rock and grey slopes fill the bottom left.
- **Props/figures:** None clearly identifiable. No labels are visible.

**What looks wrong against the request:** The request asks about the layout "under the bridge", but I see no bridge: no span, deck, or arch over the water. The water reads as a flat pool with rock banks. If the request means the area beneath a bridge in room 8552, that bridge is not visible here. This is the main gap.

**Also seen:**
- A thin orange line runs diagonally from centre-right (around the water's east end) down to bottom-left, floating above the terrain. It may be a rope, pole, or route marker.
- Jagged white triangular patches on the cliff at right-centre look like texture or geometry artifacts.
- Dark streaks on the grass to the east may be shadows or dark shrubs.

**Likely target:** Room 8552 "Mountain River" is the most likely subject, since it is the viewed and current room. My confidence is moderate (about 60%). I have no way to tell from the picture which other captured room, if any, the "bridge" refers to, and the context lists no other rooms.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. Chosen layout, row -45 west from the bridge: the river 8552 under the bridge 8537 at (456,-45); Mountain Stream 8553 a full cell at (455,-45); the bend 8554 and 8555 as the north and south halves of (454,-45); Gap in the Mountain 8556 at (453,-45), over Dark Valley 8562 ('water pouring out from a small crack'); A Landing 8557 at (453,-44), its hut's door moved with it. The ridge 8546/8549/8548 is south of the stream. Every compass way of the stream and the bridge meets (place_by_hand check). Alternative not taken: quarter cells, with 8553-8555 in (455,-45), 8556 at (454,-45) and the landing at (454,-44); it was rejected because it narrows the river to half a cell right below the bridge.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1312.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
