---
id: "MAPEDIT.1334"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-1334"
request_id: "a62ac22efb6b429d71a1e038b5746d26"
requested_at: "2026-12-01T21:08:33Z"
implementers: ["41ed1198-5748-4c30-9b04-54f6f7580719", "mapedit-1334"]
stage: "in-progress"
branch: "claude/mapedit-1334-61ee70"
worktree: "mapedit-1334-61ee70"
assignment: {"session": "41ed1198-5748-4c30-9b04-54f6f7580719", "name": "mapedit-1334", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-1334-61ee70", "branch": "claude/mapedit-1334-61ee70", "started": "2026-12-23T18:58:02Z"}
---

# MAPEDIT.1334 — idea for this rock - just render an actual huge rock and place it in the north east corner of the ro

## Request and captured context

```json
{
  "context": {
    "current_room": "22650",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22650"
  },
  "created_at": "2026-12-01T21:08:33Z",
  "description": "idea for this rock - just render an actual huge rock and place it in the north east corner of the room 9108 and the place this room on top of it, as special object?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 242576,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 49.6,
      "looking_down_degrees": 24.5,
      "position": [
        7217.07,
        27.58,
        524.13
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "a62ac22efb6b429d71a1e038b5746d26",
  "rooms": [
    {
      "authored": {
        "centre": [
          478.25,
          -66.75
        ],
        "frame": "",
        "size": [
          0.5,
          0.5
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          478,
          -67,
          3.45369553565979
        ]
      },
      "key": "mume:6833891",
      "map_id": "22650",
      "mmapper_cell": [
        478,
        -66,
        1
      ],
      "name": "On Top of the Huge Rock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:08:43.963Z"
  }
}
```

## What the picture shows

**1. View:** The camera is about 27 units above the ground and looks northeast (heading 49.6°), tilted down about 24.5°, with a 40° field of view. The viewed and current room is 22650, "On Top of the Huge Rock". Its flat grey platform sits near the centre of the frame, marked by a small figure with a teal ring.

**2. What is drawn:**
- **Platform (viewed room):** a flat, uniform grey stone slab, roughly circular, at the centre.
- **Huge rock:** a ring of large grey-green boulders with moss patches surrounds the platform. The ring is open on the far side, where the platform meets the ground. Taller stones stand at the far side and a brown-red rock sits behind it.
- **Trees:** a large dark tree on the far (north) side of the ring and a dark bushy tree on the right of the ring.
- **Below the ring (nearer, south-west):** a tall, dark grey stone column stands on the grass, under the boulders, with no obvious connection to the platform.
- **Ground:** pale green-grey grass with tall reeds, and pale dirt roads in a grid. A river runs across the far background, with more boulders along its banks.
- **Small props:** several flat dark tiles and small white arrow markers lie on the grass near the column and to the right.

**3. Against the request:** The request asks for a huge rock in the north-east corner of room 9108, with room 22650 on top as a special object. The render has no visible room 9108 and no marker showing a north-east corner, so the placement cannot be checked against the request from this picture. The boulder ring does read as a rock with the platform on top, so the concept appears to be drawn already. The tall dark column below the ring does not match a rock and may be a leftover or a separate object.

Also seen: dark flat tiles on the grass near the column and to the right, which look like grey slabs. White arrows at several points on the ground may stand for exits. The platform appears to have no walls or exit markers of its own.

**4. Likely target:** Room 22650 (map id 22650, key mume:6833891) is the piece the request concerns, and I am fairly confident of this because it is both the current and viewed room. Room 9108 is named in the request but is not in the context, so I cannot say which piece in the picture corresponds to it. The dark column is a guess at a stray object that may need removing.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: do the huge-rock model. Direction: one real huge rock model stands in the north-east corner of room 9108 and 22650 (On Top of the Huge Rock) is its top as a special object; a model request is needed (indemma-request-model). This also answers FIX.892's rock-top question for 22650 (the boulder ring is replaced); FIX.892 keeps the general case (17792).

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.892 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Placement already met by MAPEDIT.1014 (22650 is the north-east quarter of 9108's cell, a storey up). The rock itself is still not drawn: no installed model serves at its own size. Needed: about 8 x 8 m in plan, flat walkable top 4.6 m above the ground, sheer n/e/s, walkable west side, no doorway (row prop:outcrop-tor). Possible without a new model, if the user allows scaling: night_crag_foot (flat top, 1 m wide as installed) at 8x, sunk about 1 m; its west side has no checked walkable slope. claude/mapedit-1334-61ee70 @ 73f5c2bdda (model-request row only; nothing visible changes). View after a model stands: rock:9108:orbit:50:0.4:26
