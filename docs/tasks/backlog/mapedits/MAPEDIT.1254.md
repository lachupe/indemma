---
id: "MAPEDIT.1254"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "314a1c641122f15b29b4599786bb9dc1"
requested_at: "2026-11-28T00:15:11Z"
closed: "2026-12-02"
---

# MAPEDIT.1254 — this and upper rooms should be an instance. Also, again, this room draws NO WALLS

## Request and captured context

```json
{
  "context": {
    "current_room": "15690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15690"
  },
  "created_at": "2026-11-28T00:15:11Z",
  "description": "this and upper rooms should be an instance. Also, again, this room draws NO WALLS",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 29152,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.9,
      "looking_down_degrees": 34.6,
      "position": [
        5569.4,
        16.82,
        846.63
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "314a1c641122f15b29b4599786bb9dc1",
  "rooms": [
    {
      "authored": {
        "centre": [
          383,
          -89
        ],
        "frame": "space:hidden-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          374,
          -87,
          1.83947825431824
        ]
      },
      "key": "mume:14056024",
      "map_id": "15690",
      "mmapper_cell": [
        383,
        -89,
        0
      ],
      "name": "Hidden Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:15:19.028Z"
  }
}
```

## What the picture shows

**View:** The camera is at height about 16.8, looking north (heading 349.9, nearly 0) and tilted down about 35°. The viewed room is Hidden Camp (map id 15690), which is also the current room. The player marker, a small figure with a cyan ring, stands near the centre of the view.

**What is drawn:**
- **Ground:** dark grey-brown, very dimly lit throughout. Grass tufts and dark spiky plants fill the left and right sides.
- **Far north (back of room):** a dark cave-like mass at the top edge, with a row of tan boulders and rock piles along the back. There are no straight walls.
- **Centre-north:** two large tan rock pillars, side by side.
- **Left of centre:** a small tan crystal or stone, with an up-arrow beside it.
- **Centre:** the player marker with the label "NOT MAPPED ↓".
- **Centre-south:** a slatted wooden grate or trapdoor with a down-arrow on it.
- **Right of centre:** a dark pot or barrel.
- **Lower centre:** a dark signpost or post, and a dark bush or rock at the bottom edge.
- **Far north-east:** a gold rail with two small signs.
- **Top edge:** a faint up-arrow in the far distance.

**What looks wrong against the request:**
- The request says this room draws no walls. The picture agrees: the room has no wall pieces at all, only boulders and rock piles at the back. The edges are not drawn as walls.
- The request asks that this room and the upper rooms become an instance. The picture shows no instance marking, so nothing here confirms that.

**Also seen:**
- The down-arrow on the grate and the "NOT MAPPED ↓" label mean the down exit leads to an unmapped room.
- The up-arrows on the crystal and in the distance point to upper exits.

**Likely target:** Hidden Camp, map id 15690. I am fairly confident (about 80%), since it is both the viewed and current room. The upper rooms are not identified in the context, so I cannot name them.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> still on the open world, not an instance; the room shows only two plank walls on its sides with the other sides open to the hillside (15690-close.png, 15690-play-north.png); NOT MAPPED label over the floor

Look at: room 15690 and the rooms up from it: make them an instance; walls on every side

Pictures:
- <storage>/tmp/shots-s1128f/MAPEDIT.1254/15690-play-north.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1254/15690-play-south.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1254/15690-up.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1254/15690-overview.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1254/15690-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Verified 2026-11-28 failed (4d5089725): 15690 still on the open world, not an instance, two plank walls only, NOT MAPPED label. Owner: other: instances/walls. Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1254.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
