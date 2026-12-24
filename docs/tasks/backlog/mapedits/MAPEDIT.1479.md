---
id: "MAPEDIT.1479"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "89db950a049a56b627303b2e9e65ea96"
requested_at: "2026-12-19T23:32:34Z"
verification: {"visual": "Compare matched indoor and outdoor views at two distances and after re-entry. Verify the whole room separately from motion."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Identify the shown material and compare UV density, filtering and mip levels with an adjacent wall."
deep_check: "Compare matched indoor and outdoor views at two distances and after re-entry. Verify the whole room separately from motion."
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1479 — Why are the walls so pixelated?

## Request and captured context

```json
{
  "context": {
    "current_room": "117690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117690"
  },
  "created_at": "2026-12-19T23:32:34Z",
  "description": "Why are the walls so pixelated?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 157994,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.3,
      "looking_down_degrees": 20,
      "position": [
        3404.85,
        10.36,
        1227.5
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "89db950a049a56b627303b2e9e65ea96",
  "rooms": [
    {
      "authored": {
        "centre": [
          239,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          239,
          -110,
          0.152173906564713
        ]
      },
      "key": "mume:12574319",
      "map_id": "117690",
      "mmapper_cell": [
        239,
        -110,
        0
      ],
      "name": "A Small House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:32:40.432Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands south of the courtyard and looks north, with a heading of 7.3°, so the view is almost straight north. It is raised about 10 units and tilted down 20°, with a 40° field of view. The viewed and current room is A Small House (map id 117690), a walled cobbled courtyard. The player stands near the centre of the floor, marked by a cyan ring.

**2. What is drawn:**
- **Floor:** grey-brown cobblestone inside the walls. Outside the walls, a wooden plank floor lies to the west, and more cobbles run south and beyond.
- **North (far) wall:** upright wooden planks with a blocky, low-resolution texture. The lower part is a plain dark grey panel. Stone pillars stand at both back corners.
- **West (left) wall:** planks above, with an orange and dark camouflage-patterned band at the base.
- **East (right) wall:** tall planks with a camouflage band below. A wall-mounted bed or bench sits outside it, and a glowing orange brazier or lamp stands at its foot.
- **Props:** a small wooden table with two stools near the back-right, and a barrel or crate at the top of the back wall.
- **Outside:** a shingle-roofed building behind the north wall, hedges and a fence to the west, and a tracked vehicle in the top right corner.

**3. What looks wrong against the request:** The request asks why the walls look pixelated, so it is a question, not a change. The pixelation is in the wall textures: the plank surfaces on the north, west and east walls show coarse stepped blocks, and the camouflage bands look coarse too. The cobblestone floor and the outside buildings look smooth by comparison.

Also seen: the dark grey back panel is flat and untextured. The front-right camouflage wall overlaps the east plank wall at the corner. The west wall's front end stops abruptly above the wooden floor.

**4. Likely pieces:** The room A Small House (117690) is the viewed room, and I am confident of that. The pixelated pieces are most likely its wall textures on the north, east and west sides. I am less sure whether the cause is the room data or the texture assets, since the picture alone cannot show that.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Timber reads as grain and boards at the submitted camera and doorway distance. Preserve intentional seams and the room’s own finish. No enlarged texel blocks.

### Investigation, 2026-12-20

Small House 117690 has large square colour blocks on the timber. The kit export excludes interior pieces and SideKitDraw reveals legacy walls inside. Identify the visible mesh and sampler before attributing this to the exterior atlas.

See [House kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Processing and acceptance

Keep with the held Bree prototype for diagnosis. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. Matched wall and lining surfaces now share one panel. Inspect Small House from both sides with the updated timber frame.

2026-12-20 local prototype. The Small House lining now reaches the floor. See storage/bree-slopes1/inside.png and door.png. The plaster still repeats and the door face is plain.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1479.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. The new room-facing finishes and shared materials need near and distant comparisons. Keep individual visual acceptance pending.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
