---
id: "MAPEDIT.268"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b4d3311e6e4740f74a0dccc19643c4d9"
requested_at: "2026-10-31T23:21:14Z"
closed: "2026-11-15"
---

# MAPEDIT.268 — this whole place should be an instance, it takes too much space on the map! Entrances are this room,

## Request and captured context

```json
{
  "context": {
    "current_room": "1594",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1594"
  },
  "created_at": "2026-10-31T23:21:14Z",
  "description": "this whole place should be an instance, it takes too much space on the map! Entrances are this room, room 1582 and room 1962",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b4d3311e6e4740f74a0dccc19643c4d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          102.0,
          -83.0
        ],
        "frame": "space:elven-village-2",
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
          -83.0,
          1.40887844562531
        ]
      },
      "key": "mume:15430841",
      "map_id": "1594",
      "mmapper_cell": [
        102,
        -83,
        0
      ],
      "name": "Elven Village"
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

The whole place, 30 rooms (the Elven Hunting Camp 1582-1590 with the Smoking Chamber, the Elven Village 1591-1605 with the Guards' Room block and the Wooden House, 1956-1960, Abandoned Hut 1962, Stairs 116627) is ONE instance, space:elven-village-2, laid out by its own exits. Ways in: the front Hidden Path 1597 north to 1594 (this room), Portals Entrance to the Elven Hunting Camp 1581 north to Fireplace 1582 and Road to the Grey Havens 1845 north to Abandoned Hut 1962. Read: 1582's camp is taken to belong to the place because the Common Tent 1587 joins it to the village. Rejected rule spaces: guards-room, a-wooden-house, council-room, the-laughing-elf, storage-tent. Supersedes MAPEDIT.265-267.

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: done

The user's words (tools/accept.py, acc0208b.json):

> Add a ticket to generate elven village icon though and place it here! request model
>
> Otherwise it is done, set to done when ticket created [coordinator: model request icon:elven-village filed in docs/model-requests.md, set done as the user asked]
