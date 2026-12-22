---
id: "MAPEDIT.1271"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dbc5106124ee2bbd544ee35d5b272bcd"
requested_at: "2026-11-28T00:40:26Z"
closed: "2026-12-02"
---

# MAPEDIT.1271 — this are actually ice walls!

## Request and captured context

```json
{
  "context": {
    "current_room": "119319",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119319"
  },
  "created_at": "2026-11-28T00:40:26Z",
  "description": "this are actually ice walls!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 16028,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.6,
      "looking_down_degrees": 31.6,
      "position": [
        5641.47,
        19.5,
        1678.34
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "dbc5106124ee2bbd544ee35d5b272bcd",
  "rooms": [
    {
      "authored": {
        "centre": [
          379,
          -138
        ],
        "frame": "space:glacier-ice-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:glacier-ice-cave",
        "position": [
          379,
          -138,
          0
        ]
      },
      "key": "mume:13806071",
      "map_id": "119319",
      "mmapper_cell": [
        379,
        -138,
        0
      ],
      "name": "Narrow Crevasse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:40:33.023Z"
  }
}
```

## What the picture shows

**View:** The camera is near ground level, about 19.5 units up, looking roughly north (heading 6.6°) and tilted down about 31.6°. The viewed room is Narrow Crevasse (map id 119319), which is also the current room. The picture is very dark, and the view is mostly of walls and a narrow floor.

**What is drawn:**
- **Ground:** A brown-orange, sloped floor runs up the centre toward the far wall. In the foreground a dark, uneven ledge juts out at mid-left and drops toward the bottom of the frame.
- **Walls:** Dark grey-black rock fills the top and the right side, curving like a cave. The far wall and the left side show brown, speckled rock with a mottled texture.
- **Left side:** Several vertical, pale-brown pillar or stalactite-like shapes hang from the upper left near the ledge. They may be part of the rock formation.
- **Props and figures:** A small figure with a cyan glow stands on the ledge near the centre. It is most likely the player marker or a creature.
- **Doors, openings, stairs, water, buildings:** None visible.
- **Labels:** None visible.

**What looks wrong against the request:**
The request says "this are actually ice walls!" The walls are drawn as brown and grey rock, with no blue, white or translucent ice look. The texture is rough stone, not ice. Each wall should be ice instead, so the surface should be pale blue or white and glossy. The rock texture on the far and right walls is the most likely target.

**Also seen:**
- The scene is nearly black, so surface detail is hard to judge.
- The left-side pale pillars look like separate pieces that may overlap the wall.

**Likely target:** The request most likely points at the walls of Narrow Crevasse (119319), since it is the only captured room and the viewed room. I am fairly confident (about 80%). The room's space is "glacier-ice-cave", so the ice walls are expected here, but the picture shows rock texture instead. The exact wall pieces are a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1271.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
