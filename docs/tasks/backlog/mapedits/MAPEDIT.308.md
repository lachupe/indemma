---
id: "MAPEDIT.308"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d5bde27af3aa09c318f35621b678b877"
requested_at: "2026-10-31T23:50:39Z"
closed: "2026-11-15"
---

# MAPEDIT.308 — we should actually try and place the old forest part in the actual old forest, not as an instance. I

## Request and captured context

```json
{
  "context": {
    "current_room": "17374",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17374"
  },
  "created_at": "2026-10-31T23:50:39Z",
  "description": "we should actually try and place the old forest part in the actual old forest, not as an instance. It should fit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d5bde27af3aa09c318f35621b678b877",
  "rooms": [
    {
      "authored": {
        "centre": [
          166.0,
          -115.0
        ],
        "frame": "space:the-old-forest",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-forest",
        "position": [
          166.0,
          -115.0,
          0.0
        ]
      },
      "key": "mume:7012527",
      "map_id": "17374",
      "mmapper_cell": [
        166,
        -115,
        0
      ],
      "name": "Old Forest"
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

space:the-old-forest rejected (fields kept, state added): its rooms stand in the world at their MMapper cells (box 165..201 by -142..-77), no new two-rooms-in-a-cell. Caveat: its ways to the High Hay (jump 56) and from 3529's south room (jump 51) are long jumps, as the MMapper has them. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
