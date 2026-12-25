---
id: "MAPEDIT.1237"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "285b43c26fb9cc5bf9be0ea855ec4258"
requested_at: "2026-11-26T00:00:31Z"
implementers: ["9bf6695e-0156-4aee-ac21-2d436372b403", "mapedit-1236"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1237 — flickers. i guess this whole area is standing on the bridges, causeways etc

## Request and captured context

```json
{
  "context": {
    "current_room": "118677",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118677"
  },
  "created_at": "2026-11-26T00:00:31Z",
  "description": "flickers. i guess this whole area is standing on the bridges, causeways etc",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "285b43c26fb9cc5bf9be0ea855ec4258",
  "rooms": [
    {
      "authored": {
        "centre": [
          338,
          -138
        ],
        "frame": "space:the-ancient-broken-road-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-ancient-broken-road-2",
        "position": [
          338,
          -138,
          0
        ]
      },
      "key": "mume:14414370",
      "map_id": "118677",
      "mmapper_cell": [
        338,
        -138,
        0
      ],
      "name": "Bridge over a Pool of Darkness"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T00:00:36.602Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.747 covers it; this place is in its note of 2026-12-21.

## Map-edit audit 2026-12-22

The flicker half has no known cause, and the floor planned in FIX.747 is not expected to cure it. Check it first with a slow camera move (`deck:118677:orbit:0:0.8:20`); file it alone if it still flickers.

## Session 2026-12-23

Found (read in code): the game laid the deck's stated planks on the dry bed 4.5 under 118677's deck, so the chasm bottom drew as a plank floor. Changed: a dry bridge bed keeps its own ground (up to 38 bridge rooms in today's bake; not run in Godot). The flicker is NOT explained and not changed: in today's cave_shell.bin no neighbour floor reaches the bridge's cell, the L deck's two arms do not overlap; still to try is a slow camera move. 'This whole area is standing on the bridges, causeways' is not built either: it can mean the walkways should be raised over the chasm, or that they should show as laid causeways. Branch claude/mapedit-1236-87df97 @ 0cb302a8f8. View: deck:118677:orbit:0:0.8:20

## Outcome 2026-12-24: met

Partly on main since b0bf5cc589: the bed under the dry bridge 118677 no longer takes the plank floor. The flicker's cause was not found; a slow camera move at 118677 has to show whether it is still there. The raised walkways are MAPEDIT.1236, now with House kit.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
