---
id: "MAPEDIT.1246"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e96f89a985900b0c336ee5ccc5e2d219"
requested_at: "2026-11-26T22:12:20Z"
implementers: ["205ca015-f25c-4f32-b490-3234ef155d95", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-1246"]
landed: "516108910cb1 2026-12-24"
landed_work: "fd3899faa2c9"
review: {"reviewer": "independent Opus review, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "516108910cb1", "verdict": "land", "check": ["test_overlay_check.py"], "remaining": "bake, then a picture: one rock with two openings, as the user asked", "source": "<storage>/mapedit-batch/1223/sessions/review-c.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "516108910cb1 2026-12-24"}
asked_user: "2026-12-24 516108910cb1 47d3e926dcfdb616 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Done", "day": "2026-12-25", "source": "tools/accept.py, 2026-12-25-0031.json", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# MAPEDIT.1246 — wrong cave used for the entrance - it should be that one cave with two openings

## Request and captured context

```json
{
  "context": {
    "current_room": "104782",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104782"
  },
  "created_at": "2026-11-26T22:12:20Z",
  "description": "wrong cave used for the entrance - it should be that one cave with two openings",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "e96f89a985900b0c336ee5ccc5e2d219",
  "rooms": [
    {
      "authored": {
        "centre": [
          511,
          -79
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
          511,
          -79,
          2.1144700050354
        ]
      },
      "key": "mume:4284898",
      "map_id": "104782",
      "mmapper_cell": [
        511,
        -79,
        0
      ],
      "name": "Tangled Bushes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:12:30.513Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Session 2026-12-23

Cause: the icon at (511,-79.5) between 104781 and 104782 (space:hidden-path-2) named no model, so the game drew its own knob, the closed rock with one opening (baked mouth_seats 104781:north 'knob'). Change: a hand line names meshy-next/Cave_Mouth_Rock_Shoulder, the installed rock with a mouth at both ends. Reading 'that one cave with two openings' = this model is a judgement from the model geometry; other see-through pieces are Natural_Rock_Arch (a bare arch) and Rockface_Cleft_Mouth (a split crag). Not seen in game. Branch claude/mapedit-1246-072bca @ 51a62e3969. Views: 104781 and 104782 at the icon, orbit.

## Independent review 2026-12-23 · 516108910cb1 · independent Opus review, fresh context

- reviewer: independent Opus review, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 516108910cb1
- verdict: land
- check: test_overlay_check.py
- remaining: bake, then a picture: one rock with two openings, as the user asked
- source: <storage>/mapedit-batch/1223/sessions/review-c.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
