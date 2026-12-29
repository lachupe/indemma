---
id: "MAPEDIT.1383"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bd41b2c41028103e60b6abe26f1af824"
requested_at: "2026-12-08T21:15:51Z"
landed: "62ba87491e16 2026-12-09"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit orphans", "Mapedits", "Ten map edits 1227", "db435289-2b2c-4487-84a3-18a69660c81f"]
user_word: {"quote": "Close it", "day": "2026-12-29", "source": "chat with the session Ten map edits 1227; the question was: may I close 1383, the whitish walls at the log yard", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-29"
---

# MAPEDIT.1383 — and what is this set of walls? Thick, double. whitish

## Request and captured context

```json
{
  "context": {
    "current_room": "118095",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118095"
  },
  "created_at": "2026-12-08T21:15:51Z",
  "description": "and what is this set of walls? Thick, double. whitish",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 206206,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 27.1,
      "looking_down_degrees": 30.8,
      "position": [
        3041.48,
        8.35,
        661.87
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "bd41b2c41028103e60b6abe26f1af824",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -92
        ],
        "frame": "space:fields-of-combe",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216,
          -76,
          1.12941300868988
        ]
      },
      "key": "mume:1199518",
      "map_id": "118095",
      "mmapper_cell": [
        248,
        -92,
        0
      ],
      "name": "Log Preparation Site"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:16:02.882Z"
  }
}
```

## What the picture shows

**View:** The camera is elevated and looks down at about 31 degrees, heading about 27 degrees (north, tilted slightly toward east). The viewed room is 118095 "Log Preparation Site" (display position 216, -76). The camera position (3041, 8, 662) is far from that position, so the picture may not be centred on that room, or the frames differ.

**What is drawn:**
- **Walls:** Most of the structure is pale cream or whitish, with thick walls shown as two parallel slabs. The long run across the upper left (north-west of the centre) and the block at the upper right have this double look.
- **Courtyard:** A dark brown, open ground area sits in the middle of the view, enclosed on its north and west sides by the walls.
- **Doorways and arches:** A pale arched opening stands near the centre-right, with a dark recess beside it. Several openings are cut into the walls on the north side.
- **Stairs:** Grey steps descend along the lower right, in the foreground.
- **Ground:** Dark grey-brown and speckled, with bushes and grass patches at the lower right.
- **Props and surroundings:** A stone well sits at the far left, bottom. A tall orange-brown wooden tower rises at the upper right, with trees beyond and scattered trees and bushes in the background. A wooden cart or crate stands inside the courtyard.
- **Labels:** None are readable.

**What looks wrong:** The double walls are thick and whitish, as the request says. The request does not say what should replace them, so I cannot judge the walls against an expected form.

**Also seen:**
- Tall, translucent dark vertical streaks run through the centre and lower middle, like extruded or clipping geometry.
- Some wall and floor slabs look floating or misaligned, and there are overlapping pale slabs in the lower left.

**Likely target:** The request most likely points at the pale double-walled block around the viewed room 118095 "Log Preparation Site" (map id 118095). I am only moderately sure, because the camera is far from that room's display position.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1383.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-16: broken

The user's words (tools/accept.py, 2026-12-16-1807.json):

> Still the same, added additional ticket with a photo

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Aligned with House kit 2026-12-24

Stays with Mapedits; claude/me-793-walls-0939a7 does not change 118095.

## 2026-12-27

Released: waits on FIX.793, which House kit owns. No work of its own here.

## Note 2026-12-29

FIX.793 is closed. On main (nb12) the thick whitish walls at 118095 are gone: a log yard with one plank wall (v1383a, v1383b). A closer picture is ordered; then the user's word.

## Note 2026-12-29

Closer pictures on main 146bda4fbd: 118095 is a log yard with one plank wall round it; no thick or whitish wall. Waits for the user's word. /home/aza/mume/storage/rented/results/main-1229-154820-2349092/y118095.png, y118095b.png

## Closed by the user, 2026-12-29

> Close it

Source: chat with the session Ten map edits 1227; the question was: may I close 1383, the whitish walls at the log yard. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
