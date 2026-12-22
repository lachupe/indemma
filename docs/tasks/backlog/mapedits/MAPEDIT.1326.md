---
id: "MAPEDIT.1326"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "53b8a620d92dce39c69c9f2ffbc35a38"
requested_at: "2026-12-01T23:33:20Z"
landed: "159f2e74f873 2026-12-02"
superseded_by: "MAPEDIT.1351"
closed: "2026-12-03"
---

# MAPEDIT.1326 — Mmmm the small houses do not cover the sides as good as we need it. Add fences or somethng? N and W 

## Request and captured context

```json
{
  "context": {
    "current_room": "112685",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112685"
  },
  "created_at": "2026-12-01T23:33:20Z",
  "description": "Mmmm the small houses do not cover the sides as good as we need it. Add fences or somethng? N and W have no exits. This is likely the reason for the more open sides in the game.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 170094,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.8,
      "looking_down_degrees": 49,
      "position": [
        1102.26,
        50.84,
        342.59
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "53b8a620d92dce39c69c9f2ffbc35a38",
  "rooms": [
    {
      "authored": {
        "centre": [
          95,
          -54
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
          95,
          -54,
          2.01256799697876
        ]
      },
      "key": "mume:4050975",
      "map_id": "112685",
      "mmapper_cell": [
        95,
        -54,
        0
      ],
      "name": "Scrub-covered Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T23:33:28.376Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 2.8°), tilted down about 49°, at height about 51 units. The viewed room is 112685 "Scrub-covered Hills", but its display position (95, -54) is about 1000 units from the camera (1102, 343), so it is probably not at the centre of the picture. The room is most likely off-screen, toward the upper left. A small figure with a cyan ring stands on open ground near the centre, which may be the player marker.

**What is drawn:**
- **Ground:** mostly dusty brown dirt with pale grey road lines, and green grass patches at the lower centre and upper left.
- **Upper left:** a two-storey timber-and-shingle house with a tall pointed roof, and a bush hedge with a wooden fence behind it.
- **Centre-left:** a larger timber house with a shingled roof. Its front and lower side are open, showing dark beams and a dark doorway, so it has no full walls on those sides.
- **Centre:** a smaller thatched or shingled hut with a gable roof and wooden walls, with a stake nearby.
- **Upper centre:** a low brick-red wall running along the top edge of a walled yard, with a well and a small roofed shelter inside.
- **Right:** a walled garden with striped crop rows, bushes, a grey stone wall on the north-east side, and a low red wall along the south-east edge.
- **Far right and lower right:** dark boulders and scrub.
- **Left edge:** a black, void-like block at the screen edge.

**What looks wrong against the request:** The request says the small houses do not cover their sides well and asks for fences. In the picture, the large timber house at centre-left is open underneath its roof, with its front and side unwalled. The small centre hut looks walled. The yards have walls, not fences. The request also says the north and west sides have no exits, but this view does not show exits.

**Also seen:** a black void block at the left edge; dark grey boulders that may be floating or sunken at the lower right.

**Likely target:** Room 112685 "Scrub-covered Hills" (low confidence, because it is not clearly in view). The open-sided timber house at centre-left is the most likely piece the request refers to (medium-low confidence).

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).

## Superseded 2026-12-03 by MAPEDIT.1351

A fresh request on the same room (MAPEDIT.1351, 2026-12-03) carries its ask; the page shows the new one only (FIX.791 step 6).
