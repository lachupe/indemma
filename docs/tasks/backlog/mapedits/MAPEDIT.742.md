---
id: "MAPEDIT.742"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4a008c93b03cd2c57381990469ddfc5f"
requested_at: "2026-11-14T16:17:31Z"
implementers: ["17 orphaned map edits from Mapedits", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "aa82079d-2d62-4806-aa7d-f30a19e14972"]
landed: "2f210c99424a 2026-12-28"
landed_work: "291312e8e367"
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["test_edges_records.py"], "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "landed": "2f210c99424a 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.742 — same thing with the stair E U

## Request and captured context

```json
{
  "context": {
    "current_room": "5426",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5426"
  },
  "created_at": "2026-11-14T16:17:31Z",
  "description": "same thing with the stair E U",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4a008c93b03cd2c57381990469ddfc5f",
  "rooms": [
    {
      "authored": {
        "centre": [
          293,
          -81
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          293,
          -81,
          -1.95652174949646
        ]
      },
      "key": "mume:14611768",
      "map_id": "5426",
      "mmapper_cell": [
        296,
        -88,
        0
      ],
      "name": "A Stone Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:17:36.920Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Not a hand edit: as MAPEDIT.740 (block B10 / FEAT.272 S3, the opening toward the stair up east). Left for that track.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.272 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on FEAT.272 (ways up and down drawn from the words). 5426 sides all walls

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_edges_records.py
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
