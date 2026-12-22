---
id: "MAPEDIT.290"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f16a6d8b49a288729494d3c289e354c"
requested_at: "2026-10-31T23:33:59Z"
closed: "2026-11-15"
---

# MAPEDIT.290 — or actually, there is almost enough space, just squeeze eastern room into this one

## Request and captured context

```json
{
  "context": {
    "current_room": "2217",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2217"
  },
  "created_at": "2026-10-31T23:33:59Z",
  "description": "or actually, there is almost enough space, just squeeze eastern room into this one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f16a6d8b49a288729494d3c289e354c",
  "rooms": [
    {
      "authored": {
        "centre": [
          134.0,
          -88.0
        ],
        "frame": "space:michel-delving",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:michel-delving",
        "position": [
          134.0,
          -88.0,
          0.0
        ]
      },
      "key": "mume:8490842",
      "map_id": "2217",
      "mmapper_cell": [
        134,
        -88,
        0
      ],
      "name": "The Mayor's Office"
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

Mayor's Office 2217 (133.75,-88, 0.5x1) and 110143 (134.25,-88, 0.5x1) share cell (134,-88) in the world; the Cupboard 2219 went to (134,-89). The Michel Delving space did not fully dissolve: the six tunnel rooms remain an instance. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
