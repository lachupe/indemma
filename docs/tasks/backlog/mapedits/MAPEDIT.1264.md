---
id: "MAPEDIT.1264"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9d448556af6e224a168c190de5ff80d5"
requested_at: "2026-11-28T00:30:53Z"
closed: "2026-12-02"
---

# MAPEDIT.1264 — openings everywhere in the walls, but in this case this room is most likely also a cavern, so it wil

## Request and captured context

```json
{
  "context": {
    "current_room": "118914",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118914"
  },
  "created_at": "2026-11-28T00:30:53Z",
  "description": "openings everywhere in the walls, but in this case this room is most likely also a cavern, so it will be fixed",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 21508,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 332.1,
      "looking_down_degrees": 28.7,
      "position": [
        5652.06,
        10.38,
        1538.85
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "9d448556af6e224a168c190de5ff80d5",
  "rooms": [
    {
      "authored": {
        "centre": [
          378,
          -129
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          378,
          -129,
          -3
        ]
      },
      "key": "mume:14118372",
      "map_id": "118914",
      "mmapper_cell": [
        378,
        -129,
        0
      ],
      "name": "Low Roofed Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:31:00.460Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high above and behind the floor, looking northwest (heading 332°, about 28° west of north) and tilted down about 29°, with a 40° field of view. The player stands in the lit centre of the picture, on the viewed room, Low Roofed Tunnel (map id 118914). The scene is very dark, lit mainly by a spot around the player.

**2. What is drawn:**
- **Ground:** A flat, grey-brown stone floor forms a lit square in the centre. It fades into darkness at its far and near edges.
- **Player:** A small figure stands on the floor with a teal ring under it.
- **Right of the view (east side):** A pale, weathered rock formation rises from the floor near the right edge of the lit area.
- **Left and near (south-west):** Dark rock masses fill the foreground and left side, with a brown rocky slope at lower left.
- **Far (north):** A row of dark stone columns stands along a ledge at the top of the picture. A raised grey walkway or slab runs across the top right.
- **Props and lights:** Two small orange torches sit on the lower left and near the lower centre-right. A dark object lies near the lower centre.
- **Labels and markers:** The label "crackedslab" with a diamond is drawn at left. Yellow arrows float at four spots: centre-right by the rock formation, left, top right, and a downward arrow at lower left beside a thin white bracket line.

**3. What looks wrong against the request:**
- The request says the room should get openings in its walls and become a cavern. The walls around the lit floor are still mostly dark, solid rock with no visible openings, so the fix described is not yet visible.
- The floor edges on the right and near side end in a hard, straight grey line, which looks like a cut-off slab rather than cave rock.
- Arrows standing for exits appear at the rock formation, on the left, and at top right. Their meaning is unclear (guess: exits that the walls should open to).

**Also seen:** Grey, unlit flat planes at the right and lower-right edges look like floating or unfinished geometry. The dark area at top right has no clear wall surface.

**4. Rooms:** Only one room is captured, Low Roofed Tunnel (118914), and the viewed and current room are both this one. I am fairly confident (about 80%) it is the room the request means. The lit floor patch is the likely piece to fix. The "crackedslab" label may name a nearby object, but I cannot tell which.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1264.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
