---
id: "MAPEDIT.1405"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "89f66fe3e10ec47331fabd9566a13922"
requested_at: "2026-12-08T21:49:26Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 4511bc756dad3999 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1405 — exit west, and then another exit west in western room both do not cover the opening ion the cave. Th

## Request and captured context

```json
{
  "context": {
    "current_room": "6919",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6919"
  },
  "created_at": "2026-12-08T21:49:26Z",
  "description": "exit west, and then another exit west in western room both do not cover the opening ion the cave. They should be wider",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 106184,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 237.7,
      "looking_down_degrees": 35.1,
      "position": [
        5040.96,
        17.28,
        547.39
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "89f66fe3e10ec47331fabd9566a13922",
  "rooms": [
    {
      "authored": {
        "centre": [
          340,
          -70
        ],
        "frame": "space:entrance-to-a-dreadful-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entrance-to-a-dreadful-cave",
        "position": [
          340,
          -70,
          0
        ]
      },
      "key": "mume:5120948",
      "map_id": "6919",
      "mmapper_cell": [
        340,
        -70,
        0
      ],
      "name": "Sinister-looking Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:49:36.743Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about (5041, 17, 547) and looks along heading 237.7°, which is southwest, between south and west. It is pitched down 35° with a 40° field of view. The viewed room is 6919, "Sinister-looking Cave", at (340, -70, 0). The player's figure stands near the middle of the floor, so the player is most likely in this room.

**2. What is drawn:**
- **Ground:** A broad, uneven sandy-grey dirt floor, warmly lit in the centre and darker toward the edges.
- **Walls:** Tall brown rock cliffs enclose the floor. The large cliff fills the near right (east) side and the near bottom (south). A higher rock plateau rises at the far top-left (north-west).
- **Trench:** A dark, winding chasm or channel runs from the far top across the middle and along the left (west) side toward the bottom left.
- **Props:** A tall dark stone slab with an arched recess stands centre-right. A second tall dark block, labelled "rock", stands at the far top-right. Tan crates or blocks sit at centre-left, centre, far top, and bottom-left against the rock edge. A dark clay urn sits left of centre.
- **Other:** A small dark niche with an orange "CLIMB" label sits at the bottom centre, next to a tan block. A dashed white line runs down the east cliff face.

**3. What looks wrong against the request:**
- The request says the west exits should be wider to cover the cave opening. The west side of the picture is the far left, where the dark trench meets the rock wall. I cannot clearly see an opening or exit marker there, so I cannot confirm the width problem from the picture.
- **Also seen:** Flat dark panels float at the top edge (top-left and top-centre), and a dark slab sits at the top-right. A dashed line on the cliff could be a wall-edge artefact. The tan blocks look like rubble props, not exits.

**4. Likely target:** Room 6919 "Sinister-looking Cave" is the most likely target, with high confidence. The western room named in the request is not in the context, so I cannot identify it or its id. Confidence that the west exit openings are the problem is low, because the openings are not clearly visible in the frame.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1405.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
