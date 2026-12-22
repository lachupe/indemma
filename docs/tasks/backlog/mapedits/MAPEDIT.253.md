---
id: "MAPEDIT.253"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cd0d8464efbd9f1befa87d035377c562"
requested_at: "2026-10-31T23:02:05Z"
closed: "2026-11-15"
---

# MAPEDIT.253 — this whole zone including this room should be an instance. And newly laid out

## Request and captured context

```json
{
  "context": {
    "current_room": "112624",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112624"
  },
  "created_at": "2026-10-31T23:02:05Z",
  "description": "this whole zone including this room should be an instance. And newly laid out",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cd0d8464efbd9f1befa87d035377c562",
  "rooms": [
    {
      "authored": {
        "centre": [
          65.0,
          -100.0
        ],
        "frame": "space:corridor-by-massive-metal-doors",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:corridor-by-massive-metal-doors",
        "position": [
          65.0,
          -100.0,
          0.0
        ]
      },
      "key": "mume:9950368",
      "map_id": "112624",
      "mmapper_cell": [
        65,
        -100,
        0
      ],
      "name": "By an Old Dwarven Rune Stone"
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

## Batch 2026-11-01

Done: the whole zone (26 rooms, incl. By an Old Dwarven Rune Stone 112624) is one instance, display instance, front 110545 down, newly laid out (no hand cells); spec tools/place_by_hand/hand_20261101_harlond.json. Picture: ~/mume/storage/mapedit-batch/2026-11-01/B/112624-play.png (interior unchanged to look at; the change is the entry type). Undo: drop the line. Visual acceptance: pending.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
