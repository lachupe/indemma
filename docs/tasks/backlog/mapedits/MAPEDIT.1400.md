---
id: "MAPEDIT.1400"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0bb51b70de7b64527bbce054040270aa"
requested_at: "2026-12-08T21:44:24Z"
closed: "2026-12-12"
---

# MAPEDIT.1400 — no exit down visible. caves cover exits almost completelly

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
  "created_at": "2026-12-08T21:44:24Z",
  "description": "no exit down visible. caves cover exits almost completelly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 83416,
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
  "request_id": "0bb51b70de7b64527bbce054040270aa",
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
    "received_at": "2026-12-08T21:44:32.342Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands inside the viewed room, 104838 "Deep inside the Ground", at low height (about 1.5 units) and looks northeast (heading 44.1°), tilted down about 22°. The view covers the floor close to the camera and the cave wall ahead.

**2. What is drawn:**
- **Ground:** Rough, mottled brown-olive floor across the whole lower half of the picture, lighter in the centre and darker toward the edges.
- **Far wall (ahead, roughly north-east):** Dark rock with a stacked-plank panel of pale wooden slabs in the centre, roughly 4 rows high. A dark recess sits at floor level just right of the planks, with a small upright wooden post beside it.
- **Left and back:** Layered cave rock, dark brown with horizontal bands.
- **Right edge:** A large flat dark-grey slab rising from the floor, reading as a wall or cliff block with no texture detail.
- **Floor markings:** A faint pale arrow shape on the ground pointing up-left, and a small white "↓" glyph at the centre of the view, drawn as a label on the floor.
- **Figures:** None visible.

**3. What looks wrong against the request:**
- The request says no down exit is visible. The "↓" glyph is drawn but very small and sits in the middle of the floor. It is not clearly tied to an opening, so it reads as a marker with no passage under it.
- The dark recess beside the wooden planks may be the down opening, but it is hidden by the planks and rock. This is a guess.
- The request says caves cover the exits. The rock and the wooden panel look like they overlap the exit opening.

**Also seen:** The wooden plank panel looks like a placed wall or door set into the rock, and it may overlap the cave wall. The large grey slab on the right may be a block floating or clipping into the wall.

**4. Likely target:** Room 104838 ("Deep inside the Ground", key mume:1515442), the current and viewed room. The down exit is most likely the target, with the wooden panel and rock hiding it. Confidence is moderate (about 60%). The overlay file and the camera coordinates do not match the room's display position closely, so I could not confirm the exact piece.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1400.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
