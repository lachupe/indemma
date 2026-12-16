---
id: "MAPEDIT.1377"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1b5202e8632727ed738243af133de08"
requested_at: "2026-12-08T20:49:52Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 7382477be36b09c7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1377 — i think this will be a duplicate. This room is also south. Move likely better make it an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "8463",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8463"
  },
  "created_at": "2026-12-08T20:49:52Z",
  "description": "i think this will be a duplicate. This room is also south. Move likely better make it an instance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 187184,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        6914.12,
        96.17,
        294.22
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e1b5202e8632727ed738243af133de08",
  "rooms": [
    {
      "authored": {
        "centre": [
          458,
          -52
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
          -52,
          16.2771739959717
        ]
      },
      "key": "mume:1444696",
      "map_id": "8463",
      "mmapper_cell": [
        458,
        -53,
        0
      ],
      "name": "A Deep Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:49:58.893Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits high above the terrain, looking north (heading 0) and tilted down about 46°, with a 40° field of view. The viewed room is 8463 "A Deep Valley", which is the only captured room. The player's marker, a small figure with a cyan crescent, stands near the centre of the view, roughly on the ground between the dark slab and the large boulder.

**2. What is drawn:**
- **Centre:** A large grey-beige rounded boulder sits north of the player, with smaller boulders and mossy rock clusters to its west and north-west.
- **Right (east):** A dark green water body fills most of the middle-right, with pale sandy shores. Beyond it, grey cliffs and a sandy track run north-east.
- **Left (west):** A tall olive-mossy rock slab stands on the left, with a dark opening at its base. Brown rock outcrops and a green water channel lie further left.
- **Near (south, bottom of view):** Grey angled slabs and cliff faces, with a sandy patch containing pebbles at the bottom left.
- **Near centre:** A flat dark-brown slab, roughly 70×80 px, floats close to the ground.
- **Labels/markers:** Cyan arrows at the bottom centre and right edge, a red arrow near the bottom centre, and small yellow arrows at the top edge. Thin white dashed lines run across the ground.

**3. Against the request:** The request asks whether this room is a duplicate of a room to the south. The picture cannot confirm or refute that. Nothing in the view shows a second room, and no room south of 8463 is in the captured context.

Also seen:
- The dark-brown slab near the centre and the small dark rectangles at the bottom (around x 700–745, y 745–890) look like misplaced or unfinished geometry, possibly holes or missing ground (guess).
- The cyan and red arrows and the yellow top-edge arrows look like exit or marker overlays.
- Grey angled slabs at the bottom centre may be cliff geometry or overlapping pieces.

**4. Likely target:** Room 8463 "A Deep Valley" (the viewed room). I am fairly sure the request concerns this room, since it is the only one captured. I cannot identify the southern room that may be the duplicate; it is not in the context, so the duplicate pair should be checked against the map data.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1377.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
