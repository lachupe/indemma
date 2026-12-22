---
id: "MAPEDIT.1331"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fbe7799b7eeb57e99ee2ea3c12d459c6"
requested_at: "2026-12-01T20:56:54Z"
closed: "2026-12-12"
---

# MAPEDIT.1331 — this tree trunk should be a bit more to the east and it lacks an opening to the west!

## Request and captured context

```json
{
  "context": {
    "current_room": "12076",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12076"
  },
  "created_at": "2026-12-01T20:56:54Z",
  "description": "this tree trunk should be a bit more to the east and it lacks an opening to the west!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 289396,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 41.2,
      "looking_down_degrees": 48.4,
      "position": [
        3522.86,
        32.85,
        2097.95
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "fbe7799b7eeb57e99ee2ea3c12d459c6",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -165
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
          247,
          -165,
          0.70630943775177
        ]
      },
      "key": "mume:13592386",
      "map_id": "12076",
      "mmapper_cell": [
        247,
        -165,
        0
      ],
      "name": "At the Edge of a Clearing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:57:04.230Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks northeast (heading 41.2°, between north and east) and tilts about 48° down from a height of about 33 units. The viewed room is 12076, "At the Edge of a Clearing", which is also the current room. The player marker (small red figure with a cyan ring) stands on open grass just left of and below the large stump, near the middle of the picture.

**2. What is drawn:**
- **Ground:** Pale olive-green grass with scattered flowers toward the lower right. Faint grid lines mark room edges. Bare brownish earth shows at the far left and lower left.
- **Centre:** A large, solid, cut tree stump with a flat top and rough bark. It is the main object near the player.
- **Foreground (toward camera, south/southwest of view):** A dense cluster of dark shrubs running across the bottom-centre, and a dead bare tree on the left.
- **Right (southeast side of view):** Tall dark-leaved trees and olive shrubs.
- **Left and back (northwest/north side):** Large dark trees with gnarled trunks, and a smaller shrub clump.
- **Far top-right:** A grey stone wall with a rock pillar.
- **Labels:** "tangledshrubs" (left), "thinbranches" (top), "shrubs" (top right), "heavystone" (top right corner).

**3. What looks wrong against the request:**
- **Stump position:** It sits up and to the right of the player marker, which in this heading is roughly toward the east-northeast. Whether it is "a bit more east" than it should be cannot be fully judged from the picture. Treat this as a guess.
- **West opening:** The stump is drawn as a closed, solid trunk. No gap or notch is visible on its west side (the screen-left side). The request asks for an opening there, so the trunk is missing it.
- **Also seen:** The shrub and tree masses cover much of the room's edges and overlap the room boundary, so it is hard to tell where the room ends. No walls or doors are visible.

**4. Likely target:** Room 12076, "At the Edge of a Clearing" (map id 12076). The request refers to the stump, which is the only tree trunk in the room's centre. I am fairly confident (about 80%) about the room, and less sure about the exact offset amount.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.794: the missing opening west; this ticket is the trunk's place. The request was REQ of the root-cause folder 2026-12-02.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
