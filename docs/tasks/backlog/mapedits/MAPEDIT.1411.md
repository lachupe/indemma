---
id: "MAPEDIT.1411"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8f5fc19f37fe3b760f73da301ffa085e"
requested_at: "2026-12-08T22:04:01Z"
implementers: ["86c926fb-6545-4b8b-9900-667fe5624cf1", "mapedit-1411"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1411 — the roof should be there, still.

## Request and captured context

```json
{
  "context": {
    "current_room": "106590",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106590"
  },
  "created_at": "2026-12-08T22:04:01Z",
  "description": "the roof should be there, still.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 109638,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 161.9,
      "looking_down_degrees": -37,
      "position": [
        8000,
        6.15,
        909
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "8f5fc19f37fe3b760f73da301ffa085e",
  "rooms": [
    {
      "authored": {
        "centre": [
          526,
          -92
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          526,
          -92,
          1
        ]
      },
      "key": "mume:11763662",
      "map_id": "106590",
      "mmapper_cell": [
        527,
        -95,
        0
      ],
      "name": "Confusion of Webs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:04:07.509Z"
  }
}
```

## What the picture shows

**View:** The camera looks up at about 37 degrees above the horizon, on a heading of 161.9 degrees (south, slightly toward east). The field of view is 72 degrees. The viewed room is 106590, "Confusion of Webs", which is the only captured room. The camera position (8000, 6.15, 909) does not match the room's display position (526, -92, 1) in the frame "space:inside-a-dark-trunk", so the camera may be in a different frame. This is a guess.

**What is drawn:**
- **Above (north of the view, centre):** open blue sky with a bright sun at upper right. Nothing covers the top of the view.
- **Left, upper:** a large wall face with a dense brown hatched texture, like wood grain or bark, running diagonally down toward the centre.
- **Right:** a tall wall of the same texture, rising from the lower right to the top edge. A thin needle-like sliver of wall stands out near its left edge at mid-height.
- **Lower left:** a flat, dark brown surface sloping down, with a smoother texture than the walls.
- **Bottom centre and lower right:** jagged, sawtooth-edged wall tops and a rounded dark mound or ledge at the bottom centre.
- **Edges:** several wall tops end in spikes and irregular notches instead of clean edges.

**What looks wrong against the request ("the roof should be there, still"):**
- The roof of 106590 is missing. The whole upper part of the view is open sky, where the request says a roof should be.
- The wall tops at the top left, top right and centre are cut into spikes, which suggests the roof faces that should close them are absent.

**Also seen:**
- Spiky wall tops and the needle-like sliver on the right look like broken or stray faces.
- The dark flat patch at lower left may be a floor or ground piece showing through.

**Likely target:** Room 106590 "Confusion of Webs" (map id 106590, key mume:11763662). I am fairly confident, because it is the only viewed room and the request concerns a missing roof, but the camera position mismatch leaves some doubt.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1411.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1366 (Mirkwood's web tunnels lie under open sky though the game says no sun reaches them), and this ticket waits for it.

One part belongs to FIX.1194; see its note of 2026-12-21.

## Session 2026-12-23

Already met by FIX.1366 (and the 12-17 roof cap, e217ba0a04), from data only; no change, no commit. Code and layers in 240a21927b and origin/main: 9d0b892504, 366428d289, merge 97b44bf3a7; found.json draws 106590 with the shell (masonry empty). Baked cave_shell.bin of 2026-12-23 12:31, rays up from 106590 (census lid_lines): 5 of 5 straight up hit a face, 898 of 905 in all, no lid_hole; the hidden way's cut was not applied in this run (FIX.1366 checked it on a shell built in memory). Not proven: no picture. View: m1411:106590:eyes:161.9:0.646. FIX.1194 does not concern 106590 (its note of 2026-12-21).

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
