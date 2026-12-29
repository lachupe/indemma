---
id: "MAPEDIT.1640"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bc433a659566251b3ead05fbbce17ddb"
requested_at: "2026-12-29T14:09:10Z"
reporter: "86c4c606"
verification: {"visual": "In 117660 the door reveal shows one surface and does not flicker while the camera turns"}
topic_plan: "self"
fast_check: "a test over the door's reveal pieces that finds two faces in one plane, red before the cure"
deep_check: "landing gate"
track: "Hardening"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
landed: "838cbc568f13 2026-12-30"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1640 — the door frame also flickers a bit

## Request and captured context

```json
{
  "context": {
    "current_room": "117660",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117660"
  },
  "created_at": "2026-12-29T14:09:10Z",
  "description": "the door frame also flickers a bit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 150832,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 313.2,
      "looking_down_degrees": -1,
      "position": [
        3476,
        4.25,
        1213
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bc433a659566251b3ead05fbbce17ddb",
  "rooms": [
    {
      "authored": {
        "centre": [
          243.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          243,
          -111,
          0.58695650100708
        ]
      },
      "key": "mume:7892977",
      "map_id": "117660",
      "mmapper_cell": [
        243,
        -111,
        0
      ],
      "name": "Dainty Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:09:29.040Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the room at about 4 units height, looking northwest (heading 313°, the top of the map) and tilted slightly down. The viewed room is Dainty Home (map id 117660), the only captured room. The player is in this room.

**What is drawn:**
- **Ground:** dark brown wooden floorboards, with the floor running across the lower half of the view.
- **Ceiling:** exposed dark timber beams and planks across the top of the view, with a sloping roof plane.
- **Walls:** pale cream, mottled plaster on the near left and the far wall.
- **Window:** a tall, dark-framed window with blue-tinted panes on the left wall, mid-height.
- **Door:** a brown planked wooden door, open or ajar, on the right of centre in the far wall.
- **Door frame:** a narrow vertical strip of brick-textured, reddish-brown material on the left edge of the doorway, with a flat grey-brown lintel slab above the opening.
- **Other:** no figures, labels in the 3D view or water. The left edge is darkened by a vignette. The room text says the room has an exit to the north only.

**What looks wrong against the request:**
- The request says the door frame flickers. The still image cannot show motion, but the brick-textured frame strip beside the door and the lintel slab above it look like the likely source of the flicker, since they are the only parts with a different texture from the surrounding plaster.
- The frame strip appears to sit slightly off the wall plane, which may be a z-fighting symptom.
- **Also seen:** the lintel slab looks flat and grey against the warm wall, and it may overlap the beam above.

**Likely target:** Dainty Home (117660), about 85% sure. The door frame piece is the likely object, about 60% sure, because the flicker cannot be confirmed from a still picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reveal (the inner side of the opening) of the north door in 117660 shows one surface, with no stripes of a second one through it.
- The door frame does not flicker while the camera turns.
- The same fault is counted over all house doors of the same kind, and none is left or each is named.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1640.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Hardening, from the picture: the left reveal of the door opening shows fine even stripes of two surfaces, which looks like two faces lying in one plane. Not proven yet.

## Note 2026-12-29

Cause, seen in the picture four times enlarged (storage/topics/hardening-1229/1640-door-zoom.png): regular horizontal bands of light plaster and dark timber alternate over the outer part of the west cheek of the opening, the pattern of two faces in one plane. They are the wall fill round the doorway and the jamb of the planned timber frame. docs/current/house-parts.md says the fill is set back one lap (HouseKitCrown.LAP_STEP) behind the frame on the outer face; the cheeks of the opening seem not to be. Not checked in the code or by a run. Thin light slits also show between leaf and frame, above and at the hinge side.

## Note 2026-12-29

Built on fix/see-through4-1229 @ 838cbc568f (House kit), with FIX.2247: the fill's cheeks and underside stand one LAP_STEP behind the planned frame (SideKitDraw.behind_frame, also for log walls); regression check in structure_dial_smoke. Not run in the engine yet.

## Note 2026-12-29

Arch House kit took it (20:15): cure written on fix/see-through4-1229 with a regression check, not run in the engine yet; it goes with the FIX.2247 run. No bake needed.

## Note 2026-12-29

structure_dial_smoke green at 8a559241d7. The still pictures from inside 117660 do not show the reported frame closely, so the flicker itself is not yet confirmed as gone; needs the reported camera in motion.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
