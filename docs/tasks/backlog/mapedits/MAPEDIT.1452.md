---
id: "MAPEDIT.1452"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a345aff33d6107ef55be80e0060077ef"
requested_at: "2026-12-16T17:02:28Z"
follows: "MAPEDIT.1373"
verification: {"visual": "Verify requested layout/visual fix in reported room after bake"}
topic_plan: "self"
fast_check: "place_by_hand.py check and unit tests"
deep_check: "visual capture of reported room after bake"
implementers: ["agy-ca702afd"]
superseded_by: "MAPEDIT.1507"
closed: "2026-12-21"
---

# MAPEDIT.1452 — Looks awful, still. The gate is terrible

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-12-16T17:02:28Z",
  "description": "Looks awful, still. The gate is terrible",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 187994,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 346.6,
      "looking_down_degrees": 21.8,
      "position": [
        2980.06,
        7.72,
        2625.1
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "a345aff33d6107ef55be80e0060077ef",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:02:39.998Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the gate, behind the player, looking north (heading 346.6°, slightly west of north). It is raised and tilted down about 22°, with a 40° field of view. The player stands in the viewed room, Outside the South Gate of Tharbad (map id 11602), at the lower centre of the picture, marked by a cyan ring.

**What is drawn:**
- **Ground:** Large grey-tan cobbled paving fills the lower half and runs to the bottom edge. Flat olive-green ground lies beyond the left and right edges.
- **Left side:** A dark, low crenellated stone wall runs diagonally from the near corner toward the gate.
- **Right side:** A matching low wall runs from the near corner toward the far right.
- **Gate, ahead (north):** Two tall crenellated stone wall blocks flank a central opening. Ivy grows on both. The opening holds a plain brown wooden door, set back into a recess. A small stone step or block sits at the foot of the door, and a flat grey slab forms a lintel above it.
- **Behind the gate:** A pale plastered wall stretches across the centre-back. Half-timbered houses with brown roofs and a taller stone tower stand further back, with more walls at the top left and right.

**What looks wrong against the request ("the gate is terrible"):** The request names no specific fix, so the faults below are what the picture shows.
- The gate's door is a flat, untextured brown slab set in a shallow recess. It reads as a placeholder.
- The flat grey lintel above the door looks like a loose slab rather than part of the arch.
- The gate opening is a narrow gap between two wall blocks. The change from the wall's stone to the door's plain surface is abrupt.

**Also seen:** The cobbled floor ends sharply at its edges, with no edging or kerb. The side walls stop abruptly at the cobbles. The pale plaster wall behind the gate uses a different texture from the stonework. The crenellation blocks look repeated and stacked, and the wall tops show the same pattern throughout.

**Likely target:** Room 11602, "Outside the South Gate of Tharbad" (key mume:3763182). It is the only captured room and the one being viewed, so I am fairly confident (roughly 85%) that the gate piece in this room is the subject. The exact gate element is a guess from the picture alone.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The gate at room 11602 (Tharbad) is replaced or refitted so it no longer looks broken/terrible.
- Capture rooms: 11602

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1452.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-21 by MAPEDIT.1507

Same south gate at 11602, same complaint. The later report carries both views and the user's updated direction to retain the gatehouse and check the door. Visual acceptance remains pending there.
