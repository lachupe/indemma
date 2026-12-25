---
id: "MAPEDIT.1348"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c99a1b3e0f9f15b5b93f19ea4b3fc5da"
requested_at: "2026-12-01T22:44:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 847eb4bb528267d3 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): retake: all five pictures are nearly black (mean brightness 5-11 of 255), so the dim underground chamber, its room placement and its relation to the west neighbour cannot be judged; the view is too dark to see the room.
Missing view: room 119150, west side and west neighbour, eye height from inside toward west, brightly lit

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
