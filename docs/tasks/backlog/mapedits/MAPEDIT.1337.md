---
id: "MAPEDIT.1337"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f9503756e8e4e6333e24dad1534fb053"
requested_at: "2026-12-01T21:29:26Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 a4e1ed959602998e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1337 — move this room a bit to the north. Like leave 0.5 in this room and 0.5 on the northern

## Request and captured context

```json
{
  "context": {
    "current_room": "8553",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8553"
  },
  "created_at": "2026-12-01T21:29:26Z",
  "description": "move this room a bit to the north. Like leave 0.5 in this room and 0.5 on the northern",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 153818,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1,
      "looking_down_degrees": 77.1,
      "position": [
        6863.84,
        88.14,
        168.86
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "f9503756e8e4e6333e24dad1534fb053",
  "rooms": [
    {
      "authored": {
        "centre": [
          455,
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
          455,
          -45,
          10.625
        ]
      },
      "key": "mume:8173840",
      "map_id": "8553",
      "mmapper_cell": [
        457,
        -38,
        0
      ],
      "name": "Mountain Stream"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:29:33.134Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight down (77° below horizontal) with a heading of about 1°, so north is up on the picture. It is high above the ground, at height y≈88. The viewed room is 8553, "Mountain Stream", and the stream channel fills most of the centre of the frame.

**What is drawn:**
- **Ground and water:** A long, dark green-grey stream runs east–west across the middle of the picture. Its banks are pale sand or tan along the top and bottom edges.
- **North (top):** Grey and tan rocky ground with yellowed grass tufts and scattered boulders, some mossy. A brown, rust-coloured stone sits in the water's edge near the top-centre. A pale rock outcrop and slabs run along the top-left.
- **South (bottom):** Large grey stone slabs and cliff faces fill the foreground. A small grey rock island sits in the water near the centre-bottom, and a dark gap with a brown object shows at the lower-left of the water.
- **East (right):** Grey rock walls rise on the right side, with a dark circular hole in the water near the right end.
- **Corners:** Brown wooden blocks appear in the top-left and top-right corners, probably parts of nearby structures.
- **Markers:** A cyan ring with a small red item sits on the water near the centre, which is likely the selection marker for the viewed room. Thin white dashed lines run north–south near the centre and east of it, and one runs east–west across the left half of the water. These look like room outline or grid guides.

**What looks wrong against the request:** The request asks to move room 8553 a bit north, leaving 0.5 in this room and 0.5 to the north. The picture does not show clearly which offset is meant, and the dashed outline seems to sit on the water's southern side, so the room footprint may be shifted south relative to the water. This is a guess.

**Also seen:**
- The dark circular hole near the east end and the dark gap at lower-left look like holes or pits, not stream features.
- Grey slabs at the bottom and left edge look like unconnected geometry.
- The brown corner blocks may be stray pieces from other rooms.

**Likely target:** Room 8553 "Mountain Stream" (map id 8553). I am fairly sure about this, since it is the viewed and current room, but not certain about the exact offset.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-12-21: ready, not applied

SPEC READY (branch mapedit/1221-crack-valley). tools/place_by_hand/mapedit_20261221_crack_valley.json moves Mountain Stream 8553 from (455,-45) to (455,-44.5), size 1 x 1; east 8552 and west 8554 still meet it. Undo: drop the spec's line and apply hand_20261128_crack_valley.json again. Unproved: real apply and check, bake. Visual acceptance: pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this without the room grid: a half-cell move north is not visible in any picture; 8553-player, 8553-close and 8553-overview show the pool and its north shore but no cell lines, and there is no before picture to compare
Missing view: room 8553 top-down with the room grid shown (as in the map editor), the north side: the room straddling its old cell and the cell north of it, half in each

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
