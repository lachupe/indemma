---
id: "MAPEDIT.1348"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "c99a1b3e0f9f15b5b93f19ea4b3fc5da"
requested_at: "2026-12-01T22:44:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221g"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221g", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T08:00:57Z"}
---

# MAPEDIT.1348 — move this room 1west

## Request and captured context

```json
{
  "context": {
    "current_room": "119150",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119150"
  },
  "created_at": "2026-12-01T22:44:37Z",
  "description": "move this room 1west",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 14762,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.6,
      "looking_down_degrees": 45.3,
      "position": [
        5662.28,
        35.24,
        1588.35
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "c99a1b3e0f9f15b5b93f19ea4b3fc5da",
  "rooms": [
    {
      "authored": {
        "centre": [
          380,
          -131
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          380,
          -131,
          -4
        ]
      },
      "key": "mume:13766011",
      "map_id": "119150",
      "mmapper_cell": [
        379,
        -132,
        0
      ],
      "name": "Swirling Pool"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:44:45.366Z"
  }
}
```

## What the picture shows

**View:** The camera stands high (y about 35) and looks almost straight north (heading about 359°), tilted down about 45°, so the map reads as an oblique top-down view with north at the top of the picture. The viewed room is Swirling Pool (119150), which should be the lit, green-floored patch near the centre-right.

**What is drawn:**
- **Centre (viewed room):** A lit, olive-green ground patch with a dark brown rim and a small teal marker near its middle. A pale grey ramp or step sits at its north-east corner, with an upward arrow beside it. Dashed white outlines run along its south edge.
- **West of the centre:** A brown earthen path or bridge runs from the centre room to the west and joins a large, dark, irregular cave area on the lower left.
- **Lower left:** A dark cave floor with a blue-black pool and a pale grey slab. An upward arrow stands at its edge. Dashed white outlines lie along its south and west borders.
- **North-west:** A green-tinged ledge with an upward arrow and a small dark stake or post.
- **Top:** Two separate dark ground pieces joined by a thin path. A pale grey block with an upward arrow sits at the top-left, and another pale block at the top-centre.
- **Right:** Black, unlit void with a dark wall-like edge.

**What looks wrong against the request ("move this room 1 west"):**
- The viewed room sits in the centre, and the space directly west of it is occupied by the brown path and the lower-left cave. Moving it one step west would overlap that ground. This is a guess, since the picture gives no grid to confirm the target cell.
- The room's own mmapper x is 379 and its display x is 380, so the "1 west" target is ambiguous in these coordinates.

**Also seen:**
- Upward arrows stand for up exits on several rooms.
- Dashed white outlines and pale grey slabs look like unfinished or floating room-edge pieces.
- Dark terrain floats in places, with no visible ground beneath some edges.

**Likely target:** The request most likely points at Swirling Pool (119150), the viewed room. Confidence is high for the room, low for the exact target cell.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Spec ready 2026-12-21

Spec tools/place_by_hand/mapedit_20261221_swirling_pool.json on mapedit/1221-swirling-pool@6733f9f19c, not applied yet: Swirling Pool 119150 one cell west, (380,-131) to (379,-131), storey -4 unchanged, against Dark Stream 118959. No other room moves; the way up to Noisy Grotto 119151 is then no longer stacked. Needs apply --force (the older abr-troll-caverns spec holds the line). Checked offline: tests.test_specs_apply, no footprint overlap, no newly separated exit. Owed: apply with the layout guard, place_by_hand check, the drawn way up. Undo: drop the spec's line and re-apply cavern-abr-troll.json. Visual acceptance: pending.
