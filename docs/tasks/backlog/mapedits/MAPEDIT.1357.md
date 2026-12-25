---
id: "MAPEDIT.1357"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2b33b934ea21d30ca19b3d03f1ea889c"
requested_at: "2026-12-02T23:51:44Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1357 — The room info drawn details should be a developer enabled feature

## Request and captured context

```json
{
  "context": {
    "current_room": "102616",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102616"
  },
  "created_at": "2026-12-02T23:51:44Z",
  "description": "The room info drawn details should be a developer enabled feature",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 124916,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3122.5,
        12.35,
        -404.49
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "2b33b934ea21d30ca19b3d03f1ea889c",
  "rooms": [
    {
      "authored": {
        "centre": [
          221.25,
          -9
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -9,
          0
        ]
      },
      "key": "mume:15795058",
      "map_id": "102616",
      "mmapper_cell": [
        224,
        -10,
        0
      ],
      "name": "Dining Hall of the Crown"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:51:50.965Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 102616 "Dining Hall of the Crown" (Fornost) is only where the request was made; the request is about the room-info "drawn details".
- Today: the room card's Drawn/Missing/Read-not-drawn lines show only with the Developer menu on or in free travel (src/runtime/hud/room_notes_lines.gd). The Details window's "Drawn here" section is "Not a developer section" (RoomNotesLines.section, folded by default; docs/current/hud-and-input.md, Room details).
- The prop tooltip dropped its provenance on 2026-12-03 and kept it for the room details (src/runtime/rooms/prop_tooltip.gd header), so the details are where the player met it.
- Reply: the card lines are gated; the details section is not yet.

### Remaining task

Put RoomNotesLines.section() ("Drawn here") behind the developer switch in the room details window (src/runtime/hud/room_details_window.gd FOLDED_SECTIONS / room_notes_lines.gd), update docs/current/hud-and-input.md; keep Copy as JSON developer-only as now.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1377 ("Drawn here" in the room details is shown to every player), and this ticket waits for it.

## Outcome 2026-12-24: met

Its cause was FIX.1377, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
