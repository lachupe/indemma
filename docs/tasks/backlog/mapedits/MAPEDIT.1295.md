---
id: "MAPEDIT.1295"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e7c7ec2805b560a23175608fe4fcdfc0"
requested_at: "2026-11-28T11:15:43Z"
stage: "user"
branch: "mapedit/troll-caves-1129@f8cf87f2d"
stage_note: "verified by shots 2026-11-30: Collapsed Arcade 119146 now stands next to the room east; the two halls read as one built hall."
---

# MAPEDIT.1295 — move this room east, next to the actual eastern room

## Request and captured context

```json
{
  "context": {
    "current_room": "119146",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119146"
  },
  "created_at": "2026-11-28T11:15:43Z",
  "description": "move this room east, next to the actual eastern room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 15858,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.1,
      "looking_down_degrees": 44.2,
      "position": [
        5605.19,
        66,
        1663.33
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "e7c7ec2805b560a23175608fe4fcdfc0",
  "rooms": [
    {
      "authored": {
        "centre": [
          375,
          -134
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          375,
          -134,
          -3
        ]
      },
      "key": "mume:6314924",
      "map_id": "119146",
      "mmapper_cell": [
        376,
        -134,
        0
      ],
      "name": "Collapsed Arcade"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:15:49.633Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the scene, looking north-northwest (heading 347°) and tilted down about 44°, with a 40° field of view. The viewed room is the Collapsed Arcade (map id 119146). The request's coordinates are for the same room, but the picture alone doesn't show which of the two square rooms it is.

**What is drawn:**
- **Centre-left, the square room:** a flat grey stone floor enclosed by low grey stone walls on the north and west sides, with a lower wall edge to the south. It has a warm glowing light near its middle, and small dark props (rubble or furniture) are scattered across the floor. It sits on a dark, flat ground patch.
- **Centre-right (east of the first room), a second square room:** a grey floor with walls on the west, south and east sides. Its north side is covered by a rounded, rocky overhang. A small yellow arrow stands near its east wall, and a few dark props sit on the floor.
- **Top of the picture (far north):** irregular cave-like rock platforms with brown and grey mottled textures. Several yellow arrows are drawn on them, presumably exit markers. The rock forms rounded and jagged edges.
- **Far right:** a partial rock ledge with a dark recess.
- **Ground:** dark brown-black ground, with no visible figures.

**What looks wrong against the request:** The request asks to move the room east, next to the eastern room. In the picture the two square rooms are separated by a clear gap of roughly one room width, and the left room is not touching the right one. If the left room is the Collapsed Arcade, it should be shifted east to abut the right room. Nothing in the picture confirms this.

**Also seen:** Yellow arrow markers appear on the rock platforms and inside the right room, which look like exit indicators floating above the floor. The rocky overhang seems to overlap the north wall of the right room. The left room has no visible north-east corner wall.

**Likely target:** The Collapsed Arcade (119146) is most likely the left, lit square room, since the camera is centred on it and the request says it is the viewed room. I am moderately confident (about 60%). The eastern neighbour is not identified in the captured context, so I can't name it or its id.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/mapedit_1129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. Collapsed Arcade 119146 from (375,-134) to (377,-133), right west of Shattered Forge 119144 (which moved for MAPEDIT.1293). Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/mapedit_1129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.
