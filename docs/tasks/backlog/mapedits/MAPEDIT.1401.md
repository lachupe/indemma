---
id: "MAPEDIT.1401"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "360b629e084e3040884144b461457ea4"
requested_at: "2026-12-08T21:44:35Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 f85362935cba19b7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1401 — why is there double arrow?

## Request and captured context

```json
{
  "context": {
    "current_room": "104838",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104838"
  },
  "created_at": "2026-12-08T21:44:35Z",
  "description": "why is there double arrow?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 83208,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 44.1,
      "looking_down_degrees": 21.9,
      "position": [
        7664.85,
        1.55,
        846.77
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "360b629e084e3040884144b461457ea4",
  "rooms": [
    {
      "authored": {
        "centre": [
          505,
          -88
        ],
        "frame": "space:narrow-tunnel-3",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:narrow-tunnel-3",
        "position": [
          505,
          -88,
          0
        ]
      },
      "key": "mume:1515442",
      "map_id": "104838",
      "mmapper_cell": [
        505,
        -87,
        0
      ],
      "name": "Deep inside the Ground"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:44:42.260Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (7665, 1.6, 847), looking northeast (heading 44.1°) and tilted about 22° downward. It stands close to floor level in room 104838, "Deep inside the Ground" (map id 104838), and looks across the floor toward the far wall.

**What is drawn:**
- **Ground:** Uneven brown-orange rock and dirt covers the whole lower half of the frame, with some lighter, dusty patches in the middle.
- **Far wall (north-east, ahead):** Rough dark cave rock. In the upper centre sits a light-tan panel built from stacked vertical wooden planks. It looks like a flat plank wall or door texture set into the rock.
- **Right (east/south-east):** A large flat dark-grey slab rises from the floor at the right edge. It looks like a wall block or a close surface.
- **Centre-right at the base of the planks:** A small dark recess and a thin upright wooden post or stake.
- **Floor centre:** A small white down-arrow glyph floats over the ground, and a flat pale arrow shape lies on the floor just below it, pointing left toward the lower-left of the view.

**What looks wrong against the request:** The request asks why there is a double arrow. The two arrows are the small floating ↓ glyph and the flat floor arrow, and both sit at the same spot in the centre of the view. This suggests the same exit is marked twice, once as a 2D down-exit marker and once as a floor decal. This is a guess; the picture does not show the exit data itself.

**Also seen:** The right-hand grey slab and the planked panel look like flat overlapping geometry, possibly stray wall pieces.

**Likely target:** Room 104838 (confidence: high, since it is the only captured room and the viewed room). The down-arrow glyph and floor arrow are most likely the duplicate marker (confidence: moderate).

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1401.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
