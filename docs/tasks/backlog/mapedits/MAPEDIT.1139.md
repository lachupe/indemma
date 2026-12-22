---
id: "MAPEDIT.1139"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f8a59a5ec520ce985a46dc69d7097203"
requested_at: "2026-11-20T01:13:47Z"
closed: "2026-12-16"
---

# MAPEDIT.1139 — this room may be place normally and scaled ok. as it is

## Request and captured context

```json
{
  "context": {
    "current_room": "111407",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111407"
  },
  "created_at": "2026-11-20T01:13:47Z",
  "description": "this room may be place normally and scaled ok. as it is",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f8a59a5ec520ce985a46dc69d7097203",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -75.5
        ],
        "frame": "",
        "size": [
          1,
          4
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          599,
          -76,
          3.3254075050354
        ]
      },
      "key": "mume:6999185",
      "map_id": "111407",
      "mmapper_cell": [
        599,
        -77,
        0
      ],
      "name": "Twisted Mountain Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:13:52.897Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open with MAPEDIT.1140 (one relayout). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: To place 111407 normally (one cell) beside 111406 at (599,-74), the block south of it moves 3 cells north, which puts Boulder-strewn Forested Mountainside (600,-78) and Massive Forlorn Tree (601,-78) onto the two Bottom of a Chasm rooms (600,-75) and Crumbling Edge of a Chasm (601,-75): should the chasm bottom go under the crags as a storey below, or should the block move fewer cells?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Well, move it 2 rooms north then. right now the gap is too big

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: folded into MAPEDIT.1140 (one relayout ticket, FIX.791).
