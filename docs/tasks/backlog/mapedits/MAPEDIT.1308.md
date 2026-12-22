---
id: "MAPEDIT.1308"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4304fb45e1a8cc5d228b26e2519c36bc"
requested_at: "2026-11-28T11:55:51Z"
closed: "2026-12-02"
---

# MAPEDIT.1308 — i was wrong about this one in previous ticket, move it 1s

## Request and captured context

```json
{
  "context": {
    "current_room": "8550",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8550"
  },
  "created_at": "2026-11-28T11:55:51Z",
  "description": "i was wrong about this one in previous ticket, move it 1s",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 166832,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.3,
      "looking_down_degrees": 71.3,
      "position": [
        6850.45,
        169.89,
        188.26
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "4304fb45e1a8cc5d228b26e2519c36bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          454,
          -45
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
          454,
          -45,
          18.675271987915
        ]
      },
      "key": "mume:8111316",
      "map_id": "8550",
      "mmapper_cell": [
        454,
        -45,
        0
      ],
      "name": "On a Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:55:57.973Z"
  }
}
```

## What the picture shows

**View:** A high, steeply tilted camera (about 71° down) looking north (heading 359.3°) over the terrain. The camera sits well above the ground. The viewed and current room is 8550, "On a Cliff", but the captured camera position is in a different frame from the room's display position, so I cannot place the room exactly in the picture.

**What is drawn:**
- **Ground:** Mostly mottled grey rock with patches of tan and ochre sand and grass. Pale grey rock dominates the upper and central areas.
- **Walls and cliffs:** Tall grey cliff faces fill the top-centre and run down the middle. A dark shadowed cleft runs down the centre-right.
- **Stairs or steps:** Dark serrated, stair-like strips run diagonally in the lower centre (around x 540–900, y 450–660) and vertically along the right (x ~1090, y 130–380).
- **Bridge or ramp:** A brown plank-textured slab at lower right (x ~1035–1125, y 580–770), with a thin yellow line running from it up to the top right. This is the most structured piece in the frame.
- **Road:** A tan road with yellow edges curves through the upper left.
- **Props:** Boulders, shrubs and small bushes are scattered throughout.
- **Markers:** Small yellow arrows stand on the ground at several points (for example near x 1085, y 130; x 1075, y 485; x 695, y 460; x 340, y 665). These look like exit markers.

**What looks wrong against the request:** The request ("move it 1s") is unclear. I read "1s" as "one step south", but that is a guess. Nothing in the picture confirms a wrong position for 8550 itself.

**Also seen:** Floating or unclear pieces in the centre, a dark crack running across the middle, and yellow exit arrows that stand on open ground rather than on clear room edges.

**Likely target:** Room 8550 "On a Cliff" is the most likely subject, since it is the viewed room. I am only moderately sure (about 50%) that it is the room at the centre or the plank bridge at lower right. I am less sure which exact piece the "wrong" ticket referred to.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. On a Cliff 8550 is one cell south, at (454,-46), beside 8546 (its way east). Undo: drop the 8550 line.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1308.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
