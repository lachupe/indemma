---
id: "MAPEDIT.685"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6844181b5cf2decf190d0bfb75551803"
requested_at: "2026-11-13T21:25:05Z"
closed: "2026-11-14"
---

# MAPEDIT.685 — i guess the whole place south should be an instance, otherwise it takes too much space on the map

## Request and captured context

```json
{
  "context": {
    "current_room": "5049",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5049"
  },
  "created_at": "2026-11-13T21:25:05Z",
  "description": "i guess the whole place south should be an instance, otherwise it takes too much space on the map",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6844181b5cf2decf190d0bfb75551803",
  "rooms": [
    {
      "authored": {
        "centre": [
          265.0,
          -80.0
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
          265.0,
          -80.0,
          1.01902174949646
        ]
      },
      "key": "mume:7301378",
      "map_id": "5049",
      "mmapper_cell": [
        265,
        -80,
        0
      ],
      "name": "Before the Castle Gate"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Fixed in the spec tools/place_by_hand/hand_20261114_ruined_castles.json: everything south of Before the Castle Gate 5049 is one instance, space:the-old-castle-of-the-lone-lands (front 5049 south): the Old Castle Gate 5048, yard 5047, walls 5046, tower 5045, the Old Stone Building 5094, the Castle Square 5086 and the 13 rooms of the keep. The yard stack (space:the-old-castle-s-tower, castle-lonelands) and the rules' keep miniature (space:corridor) are rejected in it. Undo: drop the entries and apply castle-lonelands again. Visual acceptance: pending (no bake, no captures).

Decision 2026-11-14: decided by Fable, 2026-11-14: one instance for castle and keep; the user's 2026-11-13 request is newer than the 2026-10-09 keep-miniature choice (kept here as origin note); inside the instance the keep is drawn full size with real passages.

Follow-up after the landing: add the instances_hand row for space:the-old-castle-of-the-lone-lands (type fort, culture dunedain, state ruined, recipe walled, entrance 5049 south, kind gate, leaf grate, frame stone, size gate); it cannot go in before the space exists (hand_problems).
