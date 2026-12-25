---
id: "MAPEDIT.992"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f1985baa7ab13f23cadf4b3a98c797bf"
requested_at: "2026-11-18T21:46:28Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.992 — what is this strange formation to the north of me. It feels like there WAS some zone, everything was

## Request and captured context

```json
{
  "context": {
    "current_room": "15327",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15327"
  },
  "created_at": "2026-11-18T21:46:28Z",
  "description": "what is this strange formation to the north of me. It feels like there WAS some zone, everything was prepared for it and then it got moved, but the earth and stones and mountains ehre are gone. Please, check for a baking bug",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f1985baa7ab13f23cadf4b3a98c797bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          382,
          -145
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          382,
          -145,
          22.6630439758301
        ]
      },
      "key": "mume:9893543",
      "map_id": "15327",
      "mmapper_cell": [
        382,
        -142,
        0
      ],
      "name": "Mountain Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:46:33.449Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked (main 6ff034652; picture t992-15327.png, heights.json): the cells north of Mountain Trail 15327 (floor 104.3) hold no rooms at all; their land is a flat basin at 92-95, about 10 under the room, between mountains of 140-200 to the west and 116-120 to the east. Not a vacated cell (heights.json `vacated` lists none there; the nearest are south, 380-383,-144..-146), so no space left it; the roomless land is the land stage's/prior's. Not diagnosed further; no change.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 15327 "Mountain Trail" (the Redhorn Pass, MOUNTAINS, coord 382 -142): exits south and west only.
- Worker note 2026-11-22: the cells north hold no rooms, their land is a flat basin at 92 to 95, about 10 under the room, between mountains of 140 to 200 west and 116 to 120 east; heights.json `vacated` lists no vacated cell, so no zone moved away.
- Reply: nothing was removed and no bake bug was found; the "formation" is roomless land filled by the prior. Whether a hill belongs there is a taste call, asked.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: add to acceptance; the user rechecks Mountain Trail 15327 and either sends a screenshot or closes it. No change made to the land.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
