---
id: "MAPEDIT.546"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9637b369eac80f8c38f5f4999354f6a0"
requested_at: "2026-11-09T23:01:29Z"
implementers: ["64dfbb69-b41f-4636-b974-8cd4f224a9dc", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits"]
landed: "9b32ae4627dc 2026-12-24"
asked_user: "2026-12-24 9b32ae4627dc 17d5008967aba69e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.546 — this room needs more props of a ruined house and room below is a cellar, not a cave

## Request and captured context

```json
{
  "context": {
    "current_room": "13133",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13133"
  },
  "created_at": "2026-11-09T23:01:29Z",
  "description": "this room needs more props of a ruined house and room below is a cellar, not a cave",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9637b369eac80f8c38f5f4999354f6a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          329.0,
          -165.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          329.0,
          -165.0,
          1.81555712223053
        ]
      },
      "key": "mume:7070058",
      "map_id": "13133",
      "mmapper_cell": [
        329,
        -165,
        0
      ],
      "name": "Ruined Farmhouse"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: more ruined-house props come from the props reading (the room's words name only table, chairs, cutlery, chimney), and the cellar below (13163, TUNNEL) drawn as a cave is the cave-for-underground rule; no hand line without a prop list to add.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: go by rule, not a hand edit. (1) An underground room below a house reads as a cellar, not a cave. (2) Ruined houses get a ruin prop list (broken furniture, rubble, debris). 13133 is the picture room for both.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1357 (An underground room under a house reads as a cave, not a cellar), and this ticket waits for it.

A cause outside the map data is filed as FIX.1358 (A ruined house has whole furniture and no ruin props).

## Aligned with House kit 2026-12-24

Mapedits may do it: cellar and ruin props only, no change to the house's walls or roof.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
