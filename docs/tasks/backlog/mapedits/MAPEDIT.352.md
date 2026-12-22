---
id: "MAPEDIT.352"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2ad8553b4a30491394c5188d0a3172a0"
requested_at: "2026-11-07T00:29:54Z"
closed: "2026-11-15"
---

# MAPEDIT.352 — why are there houses in this and nothern room?

## Request and captured context

```json
{
  "context": {
    "current_room": "120504",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120504"
  },
  "created_at": "2026-11-07T00:29:54Z",
  "description": "why are there houses in this and nothern room?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2ad8553b4a30491394c5188d0a3172a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -106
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
          213,
          -106,
          2.71654200553894
        ]
      },
      "key": "mume:2716930",
      "map_id": "120504",
      "mmapper_cell": [
        213,
        -106,
        0
      ],
      "name": "Greenway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:29:59.738Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Answered, no hand line: the houses at Greenway 120504 are the reading 'some decrepit buildings' (two frontage houses, east side) of its own words, the ruined town beyond; 120469 holds no house. Needs a reading decision, not a map edit. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
