---
id: "MAPEDIT.1314"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b40f3a9e49dc3004fa357dfa079d9adb"
requested_at: "2026-11-28T12:17:50Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1314 — north lacks an entrance, a cave

## Request and captured context

```json
{
  "context": {
    "current_room": "11595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11595"
  },
  "created_at": "2026-11-28T12:17:50Z",
  "description": "north lacks an entrance, a cave",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 67756,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 49.7,
      "position": [
        2990.48,
        38,
        2544.52
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b40f3a9e49dc3004fa357dfa079d9adb",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -192,
          -1
        ]
      },
      "key": "mume:1187936",
      "map_id": "11595",
      "mmapper_cell": [
        218,
        -200,
        0
      ],
      "name": "Under the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:18:08.355Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 2.4°), tilted about 50° down, at height 38. The viewed room is "Under the Bridge" (map id 11595), the dark-water tile in the centre of the picture.

**What is drawn:**
- **Centre (viewed room):** dark, murky water with pale ripples, running roughly left to right across the tile. Green grassy banks line its north and south edges.
- **North edge of the viewed room:** flat olive ground with a row of pale boulders along the water's edge. No rock face, cave mouth, archway or dark opening is visible. A thin dark dashed line marks the room boundary running up from the bank.
- **Far north, beyond the boundary:** bare olive ground. A grey stone wall with crenellations and a stone pier stands to the north-east, with an orange wooden deck beside it.
- **West (left):** water continues in a neighbouring tile. A small grey stone step sits at the water's edge.
- **East (right):** more water, with a timber-roofed stone building in the south-east corner.
- **South edge:** boulders and grass along the bank.
- **Props and lines:** thin stepped orange and dark lines float over the northwest ground, looking like edge or exit markers rather than geometry.

**What looks wrong against the request:**
- The request says the north side needs a cave entrance. The north edge of 11595 shows only open ground and boulders, so no cave is drawn there. It should be a rock-walled cave opening in the north wall.

**Also seen:**
- The stepped orange and dark lines in the northwest look like floating exit or border markers.
- The grey step on the west bank looks like it sits partly on the water.

**Likely target:** Under the Bridge, map id 11595 (current and viewed room). I am fairly confident (about 80%), since it is the only captured room and its north edge is the one that looks empty. I have not seen the other tiles' data, so I can't rule out a neighbouring room.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> same, FABLE LIST

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1314.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
