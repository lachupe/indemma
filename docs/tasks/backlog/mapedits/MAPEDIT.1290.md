---
id: "MAPEDIT.1290"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "33e2862a2c446348af3bce4e478a6e7b"
requested_at: "2026-11-28T01:07:12Z"
implementers: ["432b166b-41e1-4a6d-b3e7-1eeddedad4ea", "mapedit-1290"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1290 — this room in the room w s w is strange. why do we have it?

## Request and captured context

```json
{
  "context": {
    "current_room": "13404",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13404"
  },
  "created_at": "2026-11-28T01:07:12Z",
  "description": "this room in the room w s w is strange. why do we have it?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 16378,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 241.1,
      "looking_down_degrees": 20.6,
      "position": [
        4925.13,
        16.22,
        1974.08
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "33e2862a2c446348af3bce4e478a6e7b",
  "rooms": [
    {
      "authored": {
        "centre": [
          331,
          -160
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          331,
          -160,
          -1
        ]
      },
      "key": "mume:4445574",
      "map_id": "13404",
      "mmapper_cell": [
        331,
        -160,
        0
      ],
      "name": "Living Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:07:18.614Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly west-southwest (heading 241.1°, between south-west and west) and tilts about 20.6° downward, with a 40° field of view. The viewed room is Living Quarters (map id 13404). Its display position (331, -160) is far from the camera position (4925, 16, 1974), so I cannot confirm from the numbers alone which room the player stands in.

**What is drawn:**
- **Ground:** A large flat plaza of dark brown-grey stone fills the lower half and runs toward the viewer. A pale grey slab sits on it near the centre-bottom.
- **Centre:** A rocky mound rises with a warm, lit tan surface. A small figure stands at its base. A diamond label reads "slab" above the mound, and the label is the only text in the view.
- **Left (south-west side):** A low wall of rough stacked stone blocks with tall, irregular tops, running away from the viewer.
- **Right (north-west side):** A carved wall with a recessed arched niche or doorway-like panel. A lamp post stands in front of it, and a second lamp post stands near the centre.
- **Far right:** A small red light, possibly a torch or brazier.
- **Overhead:** Dark, tiered slab shapes hang over the mound and the far right, looking like overhanging or floating roof pieces.

**What looks wrong against the request:** The request calls this room "strange" and asks why it exists. The likely oddity is the overhead tiered slabs, which appear to float with no supporting structure, and the "slab" labelled object on the mound. The lamp posts and carved wall look like ordinary room dressing.

**Also seen:** Floating or hanging dark slabs above the mound and right side. The pale grey slab on the plaza floor may be a stray or misplaced piece. The scene is very dark, so wall edges and the lower plaza are hard to read.

**Likely target:** Living Quarters (map 13404), the viewed room. Confidence is low to moderate. The request names a room to the west-southwest, and the camera heading matches that direction, but the captured context only includes 13404, so I cannot confirm the exact room from the picture.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/hand_20261129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. The room inside a room was the rules' house of Worn Stairs 13408 (west, south, west of 13404), a little building drawn in the cave; the house space:worn-stairs is rejected, 13408 is a plain hall room. Undo: drop the space:worn-stairs line. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/hand_20261129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> THis exact room is not a cave, its a noldor indoors

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1290.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 13404 "Living Quarters" (Eregion, INDOORS, data/map/rooms/013.txt) is the great empty hall of former apartments, haunted; exits north 13402 (Hall of Celebration), east 13405 (Burned Workshop), and a hidden door "slab" west to 13406 (Damp Cavern, whose east door "boulder" is the other side).
- The "room in the room w s w" was the rules' little house of Worn Stairs 13408; it was rejected by hand in the 2026-11-29 batch (see Outcome above; spec tools/place_by_hand/hand_20261129_misty_west.json).
- At acceptance 2026-12-01 the player added: "THis exact room is not a cave, its a noldor indoors". FIX.797 line for 1290 names it: the room's kind and wall kit, a map edit.
- Why it exists: it is a real MUME room; nothing to remove.

### Remaining task

Give 13404 the kind of a worked Noldorin indoor hall (readings_materials family worked, culture noldorin, stone walls, flagstone floor) so it no longer reads as a cave; confirm in a picture.

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.

## Session 2026-12-23

Answer: w, s, w of 13404 is Worn Stairs 13408, a real tunnel room with stairs up to 13189; it looked like a room in a room because the rules drew a house on it, rejected by hand 2026-11-29 and gone from the 2026-12-23 bake. 'Noldor indoors' (13404: elven, worked, dressed stone, flagstones) is in that bake too; its face to 13406 is elven, only the cavern's face is rock. No change, no commit. Not seen in a picture. Views: 13404 eyes 270, 13404 and 13408 orbit 45:0.6:12.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
