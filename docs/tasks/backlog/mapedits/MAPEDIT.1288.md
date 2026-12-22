---
id: "MAPEDIT.1288"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "95acc0aa1c19728aac6f3c550b67a934"
requested_at: "2026-11-28T01:06:02Z"
closed: "2026-12-02"
---

# MAPEDIT.1288 — this should be also a room like rooms E and N

## Request and captured context

```json
{
  "context": {
    "current_room": "13404",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13404"
  },
  "created_at": "2026-11-28T01:06:02Z",
  "description": "this should be also a room like rooms E and N",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 21558,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.4,
      "looking_down_degrees": 37.4,
      "position": [
        4877.91,
        30.79,
        2045.13
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "95acc0aa1c19728aac6f3c550b67a934",
  "rooms": [
    {
      "authored": {
        "centre": [
          331,
          -160
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          331,
          -160,
          -1
        ]
      },
      "key": "mume:4445574",
      "map_id": "13404",
      "mmapper_cell": [
        331,
        -160,
        0
      ],
      "name": "Living Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:06:10.035Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost due north (heading 6.4°, north is up on the map) and tilts about 37° downward from roughly 31 units up. The viewed room is 13404 "Living Quarters" in the space hall-of-celebration. The camera position (4877, 2045) does not obviously match the room's display position (331, -160), so the link between them is unconfirmed.

**2. What is drawn:**
- **Centre, near:** a raised, lit tan-brown ground patch with a small light glow, with dark cut-outs at its back edge.
- **Left and lower-left:** dark, shadowed ground with grey, untextured flat areas.
- **Right, near:** a dark floor bounded by a low tan wall running diagonally to the far right, with a small arched recess near its end.
- **Far, top:** a long wall with arched openings, and an arched gateway in the middle-right.
- **Columns:** tall tan pillars stand in the middle distance (at about x 650, 825, 855, 1005), and dark pillars stand near the gateway.
- **Labels:** a "slab" label with a diamond marker sits at the left of the central patch.

**3. What looks wrong against the request:** The request asks for a room "like rooms E and N", but only room 13404 is in the context, so I cannot compare it with those rooms or check which of them this room should match.
- Also seen: large grey untextured slabs at the left and bottom, which look like missing or unfilled terrain.
- Also seen: the central patch appears set into a dark pit with holes at its back edge, which may be a sunken or misplaced piece.
- Also seen: the tall pillars appear to stand on the ground without visible bases, so they may be floating or sunken (guess).

**4. Likely target:** Room 13404 "Living Quarters" (mume:4445574) is the only captured room and the viewed room, so the request most likely concerns it. I am moderately sure of this. The rooms named E and N are not in the context, so I cannot identify them.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): what differs from rooms E and N needs a look at the drawn room; the likely cause is its reading's materials (earth floor, timber roof, readings_materials) unlike its neighbours, and a materials override's look cannot be checked without a bake. Left open.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1288.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
