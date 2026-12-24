---
id: "MAPEDIT.1316"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit workers session"
request_id: "0f2b0c9024f1bdb4de68794ec61c77bd"
requested_at: "2026-11-29T11:40:02Z"
review: {"reviewer": "fresh review agent, second look", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "116d304ab003", "verdict": "land", "check": ["occupant_bodies_smoke", "creatures_smoke", "room_mobs_smoke"], "remaining": "A dead beast sinks into the floor; a body hand-picked for a revealed Something applies to every Something", "source": "storage/mapedit-batch/1223/reports/review-1316.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "MAPEDIT.1316 session", "Mapedit workers session", "Mapedits", "dca08138-426f-4641-b46f-a10c7f579837"]
stage: "handed-over"
branch: "fix/me-1316-unseen-bodies@d513b67a4e2e9f4d49e8ae81a6d1d5dc47d01781"
worktree: "mume3d-take-ticket"
stage_note: "Same tree as 116d304ab0 (gate PASSED 7 of 7, review LAND, the user: Yes, land both), plus an empty commit with the Fixes: line package wide1224 missed. No bake."
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedit workers session", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "fix/me-1316-unseen-bodies@d513b67a4e2e9f4d49e8ae81a6d1d5dc47d01781", "started": "2026-12-24T16:42:17Z"}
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

## User's decision 2026-12-24

Asked: "Shall every 'Something' be drawn as one dim, see-through grey figure?" The user: "Yes, grey figure, but quality one".

## The user's look, 2026-12-24

On the pictures of the solid grey hooded figure (close up, beside a farmer, in a dark cave): "Yes, land it". Known and accepted for later: an unseen mount or beast gets the same figure; lying dead it is a flat heap; a body hand-picked for a revealed Something would apply to every Something.

## The user's look at the beast, 2026-12-24

On the pictures of the grey beast (beside a farmer, with a rider, in a dark cave): "Yes, land both".

## Independent review 2026-12-24 · 116d304ab003 · fresh review agent, second look

- reviewer: fresh review agent, second look
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 116d304ab003
- verdict: land
- check: occupant_bodies_smoke, creatures_smoke, room_mobs_smoke
- remaining: A dead beast sinks into the floor; a body hand-picked for a revealed Something applies to every Something
- source: storage/mapedit-batch/1223/reports/review-1316.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
