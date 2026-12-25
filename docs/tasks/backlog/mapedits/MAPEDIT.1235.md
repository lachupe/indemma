---
id: "MAPEDIT.1235"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5fba9a0064c6ef9fa99cfe6ad8f4e0b"
requested_at: "2026-11-25T23:57:21Z"
landed: "65489570f3c4 2026-12-22"
asked_user: "2026-12-24 65489570f3c4 9ab8f3008a967673 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1235 — big, blakc altar is missing or should be more prominent

## Request and captured context

```json
{
  "context": {
    "current_room": "118460",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118460"
  },
  "created_at": "2026-11-25T23:57:21Z",
  "description": "big, blakc altar is missing or should be more prominent",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "c5fba9a0064c6ef9fa99cfe6ad8f4e0b",
  "rooms": [
    {
      "authored": {
        "centre": [
          351,
          -111
        ],
        "frame": "space:small-cave-5",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:small-cave-5",
        "position": [
          351,
          -111,
          0
        ]
      },
      "key": "mume:3340316",
      "map_id": "118460",
      "mmapper_cell": [
        351,
        -111,
        0
      ],
      "name": "Black Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:57:27.121Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `prop:ancient-black-altar (installed and placed in five rooms, piece icons_ancient_black_altar; gem study docs/gem-studies)`
- Classification: READY
- Place: map room 118460 Black Altar (the Ancient Broken Road, domed cave of black crystals); same altar as MAPEDIT.964 (101448)
- Culture: corrupt / Morgoth-worship; shrine of a malevolent force (neutral evil)
- Tone: grim, sacred-in-a-dark-way, black crystal, scorched
- Existing models checked: request list row prop:ancient-black-altar: rows gem.black-altar-ROOM for 101448, 15932, 119746, 116468, 38169; 118460 is not among them
- Verdict: READY: the altar exists; place it on the floor of 118460 (a gem row, prominent: the rooms centre) as for the five rooms; 964 and 1235 are one job.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
