---
id: "MAPEDIT.1031"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f45d5cdcb255daf6233fe4d0103a0273"
requested_at: "2026-11-18T23:57:21Z"
closed: "2026-11-20"
---

# MAPEDIT.1031 — this room should be placed in the world, where it belongs. watch out with the diagonal way up to the

## Request and captured context

```json
{
  "context": {
    "current_room": "9575",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9575"
  },
  "created_at": "2026-11-18T23:57:21Z",
  "description": "this room should be placed in the world, where it belongs. watch out with the diagonal way up to the west south. The west south room should be raised, probably",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f45d5cdcb255daf6233fe4d0103a0273",
  "rooms": [
    {
      "authored": {
        "centre": [
          504,
          -67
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
          504,
          -67,
          1.96841037273407
        ]
      },
      "key": "mume:10455488",
      "map_id": "9575",
      "mmapper_cell": [
        504,
        -67,
        0
      ],
      "name": "Inside Honey Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:57:27.064Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: Honey village laid out by its ways: Animal Paddock 9574 and Inside Honey Village 9575 squeezed into the empty cell east of Worn Path 9514 (501,-67; read as the cell south of Grazed Field 9581, which the user called 9580), the paddock north half, the village south half; Bee Farm 9578 one west of Cultivated Fields 9512 (501,-68); the Bee-keeper's Abode 9576 alone an instance drawn as a house on the border between 9575 and 9578 (the rules' bee-farm rejected); the Trapper's Lodge with its Stash 9579 an instance east of 9575. HS.682: Hill above a Village 9513 (the diagonal way up) at least 1.5 over 9575. Undo: drop the lines and HS.682. Visual acceptance: pending.
