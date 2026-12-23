---
id: "MAPEDIT.731"
kind: "mapedit"
status: "blocked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "08805d862d0aa361b24a80679e42fbd1"
requested_at: "2026-11-14T16:04:30Z"
---

# MAPEDIT.731 — this is a prison cell, needs some better props and walls etc

## Request and captured context

```json
{
  "context": {
    "current_room": "5097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5097"
  },
  "created_at": "2026-11-14T16:04:30Z",
  "description": "this is a prison cell, needs some better props and walls etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "08805d862d0aa361b24a80679e42fbd1",
  "rooms": [
    {
      "authored": {
        "centre": [
          268,
          -84
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          268,
          -84,
          -1
        ]
      },
      "key": "mume:8448576",
      "map_id": "5097",
      "mmapper_cell": [
        268,
        -85,
        0
      ],
      "name": "Prison Cell"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:04:36.065Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: the props track's (5097 Prison Cell: the words name a small deep hole in a corner, a broken cot, a torn and scattered mattress, crude iron bars across the way west); not a layout change, left open for the props rule from the words.

## Status 2026-12-23

Looked into today; it waits on two models: a torn straw mattress on a cot, a small floor hole. shackles east, iron-bar door west, cot, skeleton, flagstones; words still missing: "A small deep hole" in a corner, "mattress is torn and scattered"

## Model approved 2026-12-24

The user approved the new model for this place: "Yes" (MAPEDIT.731: "Yes, both", the cot and the floor hole). Being made with Meshy; branch mapedit/model-requests-1223.
