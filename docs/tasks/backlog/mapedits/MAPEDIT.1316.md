---
id: "MAPEDIT.1316"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0f2b0c9024f1bdb4de68794ec61c77bd"
requested_at: "2026-11-29T11:40:02Z"
---

# MAPEDIT.1316 — something, unseen mobs, need an extra model

## Request and captured context

```json
{
  "context": {
    "current_room": "3930",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3930"
  },
  "created_at": "2026-11-29T11:40:02Z",
  "description": "something, unseen mobs, need an extra model",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0f2b0c9024f1bdb4de68794ec61c77bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -10
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -10,
          0
        ]
      },
      "key": "mume:10751405",
      "map_id": "3930",
      "mmapper_cell": [
        216,
        -10,
        0
      ],
      "name": "Cockfighting Grounds"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-29T11:40:13.813Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: none yet (unseen mobs at the Cockfighting Grounds)
- Classification: needs the user's decision, no row written
- Place: map room 3930 Cockfighting Grounds (Fornost): the words name roosters, a bear and dogs, or a captured orc
- Culture: Fornost (Men of Arnor, a town pit)
- Tone: grim, rowdy, cruel
- Existing models checked: the room has no mob entry in data/mobs/room_mobs.json and the ticket has no picture; data/things/mob/rooster.json is briefed with no model
- Verdict: the question is in the QA ask list for the user; the ticket stays open and gets a row only after the answer.

## Map-edit package 2026-12-21

It waits for a decision of the user. 3930: "something, unseen mobs, need an extra model". Question: "Shall every unseen mob be one dim, shapeless, shrouded figure?" Recommended: yes. Then it is a small code ticket: `data/mobs/mobs.json` has the entry "something" with no names and no model.
