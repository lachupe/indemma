---
id: "MAPEDIT.985"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "efb8dbc73e184143a73b72f4ca72ab86"
requested_at: "2026-11-18T21:37:46Z"
closed: "2026-11-28"
---

# MAPEDIT.985 — the wall to the north is missing, i think it dropped down somehow

## Request and captured context

```json
{
  "context": {
    "current_room": "38203",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "38203"
  },
  "created_at": "2026-11-18T21:37:46Z",
  "description": "the wall to the north is missing, i think it dropped down somehow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "efb8dbc73e184143a73b72f4ca72ab86",
  "rooms": [
    {
      "authored": {
        "centre": [
          101,
          -209
        ],
        "frame": "space:moria",
        "size": [
          1,
          1
        ],
        "storey": 14
      },
      "display": {
        "frame": "space:moria",
        "position": [
          101,
          -209,
          14.5
        ]
      },
      "key": "mume:1454494",
      "map_id": "38203",
      "mmapper_cell": [
        98,
        -164,
        0
      ],
      "name": "The King's Private Hoard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:37:51.958Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Cause found 2026-11-22 (s985, side view north): 38203's north side is faced only by 37392, a room squeezed to half a cell (rect 0.5 wide, floor -2.7 against 38203's 2.3): the bake lays the shared wall only over 37392's half and seats it on 37392's lower floor (pieces z -2.7..2.05), and the other half of the side has no edge at all, so it stands open. Edge table work (a side half faced by a squeezed room); not fixed here, proposed as a FIX. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Walls worker round 3, 2026-11-22

Fix on fix/miniature-walls (bake/side_frames.py rests(), under()): 38203's north lay along 37392 (half a cell, a shared edge whose wall has a tier at 38203's floor) and, for the rest, along the lone south wall of 37393, 4 units lower (floor -1.7 against 2.3), which stands on its own floor and tops out under 38203's: that stretch was open. A side along another room's lone wall more than half a storey lower now lays its own rest at its floor. 13 such rests across the frames (Moria 37077, 37915, 37887, 37907, 37301, 37322, 37325; 96692, 96689, 96971, 96686; 38203). No shared off-grid cover rule existed on origin/fix/broken-ground (read 2026-11-22); this one is the frames' rests. Test: test_side_frames test_a_side_along_a_lower_rooms_lone_wall_lays_its_own_rest. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The north wall of 38203 is still missing or sunk: east and west have tall walls, but the north edge shows only a low lip with a black gap up to the ceiling beams.

Look at: 38203-side-north, 38203-close, 38203-down

Pictures:
- <storage>/tmp/shots-ef78-b4/MAPEDIT.985/38203-play-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.985/38203-side-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.985/38203-down.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.985/38203-overview.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.985/38203-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The rest edge of 38203 north was laid as a twin of 37393's lone south wall (one segment per line, held `twin`), so nothing of its own stood. Fix: a twin whose rooms stand more than half a storey lower does not hold the side; it lays its own kit wall (side_compose.py, side_small.below()). Offline (frame lay of space:moria): rest:north/38203#0 has 6 cave wall modules at 38203's floor (foot 1.95, tops 6.4-6.7). Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The north wall stands now, but its east-most module is set lower than the rest, leaving a black slit under the ceiling beam at the right.

Look at: 38203-side-north, right quarter

Pictures:
- <storage>/tmp/shots-4b17-b4/MAPEDIT.985/38203-play-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.985/38203-side-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.985/38203-down.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.985/38203-overview.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.985/38203-close.png
