---
id: "MAPEDIT.266"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a9b6210c727ff8b09852ee13633bab8"
requested_at: "2026-10-31T23:18:40Z"
closed: "2026-11-02"
---

# MAPEDIT.266 — this room and room to the west may be just squeezed together and of normal world room type, no need 

## Request and captured context

```json
{
  "context": {
    "current_room": "1598",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1598"
  },
  "created_at": "2026-10-31T23:18:40Z",
  "description": "this room and room to the west may be just squeezed together and of normal world room type, no need in miniature",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a9b6210c727ff8b09852ee13633bab8",
  "rooms": [
    {
      "authored": {
        "centre": [
          102.0,
          -82.0
        ],
        "frame": "space:guards-room",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          102.0,
          -82.0,
          1.40887844562531
        ]
      },
      "key": "mume:14832254",
      "map_id": "1598",
      "mmapper_cell": [
        102,
        -82,
        0
      ],
      "name": "Guards' Room"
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

Superseded by MAPEDIT.268 (later, decisive word: "this whole place should be an instance ... Entrances are this room, room 1582 and room 1962"). The pair is now a part of the Elven Village instance (space:elven-village-2), not squeezed into normal world rooms; the rule house space:guards-room is rejected.

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Superseded by MAPEDIT.268 (the user's later word: the whole place an instance); the pair is part of space:elven-village-2 on origin/main 4bf449eb8. Its look is accepted with MAPEDIT.268.
