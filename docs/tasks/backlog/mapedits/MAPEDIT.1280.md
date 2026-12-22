---
id: "MAPEDIT.1280"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ceefeaf21f5fc8bdf400e1da1e97f617"
requested_at: "2026-11-28T00:55:51Z"
closed: "2026-12-02"
---

# MAPEDIT.1280 — there we need to start drawing a bridge to the east, but the bridge is crumbled

## Request and captured context

```json
{
  "context": {
    "current_room": "14688",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14688"
  },
  "created_at": "2026-11-28T00:55:51Z",
  "description": "there we need to start drawing a bridge to the east, but the bridge is crumbled",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 157682,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.7,
      "looking_down_degrees": 53.4,
      "position": [
        5122.13,
        100.39,
        2184.85
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "ceefeaf21f5fc8bdf400e1da1e97f617",
  "rooms": [
    {
      "authored": {
        "centre": [
          346,
          -169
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
          346,
          -169,
          9.69429302215576
        ]
      },
      "key": "mume:14710298",
      "map_id": "14688",
      "mmapper_cell": [
        346,
        -169,
        0
      ],
      "name": "By the Crevice"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:55:59.941Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 0.7°) from high above (height about 100), tilted down about 53° with a 40° field of view. The captured room is By the Crevice (map id 14688), but its display position (346, -169) is far from the camera position (5122, 2185), so the room is probably not the screen centre. The viewed room is not clearly visible.

**What is drawn:**
- **Ground:** Pale sandy-beige terrain with grey-brown rock patches. Rocky outcrops and a raised ridge run through the centre.
- **Water:** Dark green murky water fills the left side and the lower-left, with a pool at the bottom-centre.
- **Crevice:** A dark recess in the slope at upper-centre (around x 760, y 190), possibly the crevice the room is named for (guess).
- **Bridge:** A grey stone causeway runs roughly east-west across the lower-middle of the view, angling up to the right. It is broken: a left section ends near x 1015, a gap follows, and a right section resumes near x 1040 and ends at about x 1145. Green bushes sit on and beside the broken end.
- **Vegetation:** A dense dark-green tree cluster fills the upper right, with dithered grey patches over it.
- **Small items:** Thin yellow markers stand at several points (around x 830, 963, 1078, 920, y 270–400). A few grey semi-transparent flat slabs sit near the centre. A dark spot and a dark cave opening are on the left and lower left.

**What looks wrong against the request:**
- The bridge to the east is crumbled. The gap in the causeway near x 1020–1040 is the break, and the right section is cut off short of the ground beyond. The request asks for a bridge to be started there, so this gap should be filled with bridge pieces.
- A bush overlaps the right bridge section, so the bridge end is hidden.

**Also seen:** Dithered grey overlays on the trees, grey slabs floating at the centre, and a long thin yellow line running from the bridge area down toward the bottom edge.

**Likely target:** The eastern bridge is most likely not in room 14688 but in an adjacent room whose id is not in the context. I cannot name it. Confidence that the request concerns this bridge: fairly high. Confidence that 14688 is the room to edit: low.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1280.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
