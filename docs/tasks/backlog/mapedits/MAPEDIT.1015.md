---
id: "MAPEDIT.1015"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f8bb1d621d554afd983ad154b1447f4b"
requested_at: "2026-11-18T23:39:42Z"
closed: "2026-11-20"
---

# MAPEDIT.1015 — this does not have to be a miniature, it's all one big instance including ES and S and all rooms bel

## Request and captured context

```json
{
  "context": {
    "current_room": "9169",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9169"
  },
  "created_at": "2026-11-18T23:39:42Z",
  "description": "this does not have to be a miniature, it's all one big instance including ES and S and all rooms below",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f8bb1d621d554afd983ad154b1447f4b",
  "rooms": [
    {
      "authored": {
        "centre": [
          470,
          -74
        ],
        "frame": "space:scorched-mansion",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-burned-down-village",
        "position": [
          470,
          -74,
          0
        ]
      },
      "key": "mume:7709665",
      "map_id": "9169",
      "mmapper_cell": [
        470,
        -74,
        0
      ],
      "name": "Scorched Mansion"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:39:47.238Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the rules' miniature space:scorched-mansion is rejected by hand: its seven rooms are already rooms of the hand instance space:the-burned-down-village with the Ruined Yard 9171, the Broken Well 9170 and the Bottom of the Well 17931, so the whole is one instance. Spec tools/place_by_hand/hand_20261119_anduin_vales.json. Undo: drop the rejection, apply again. Visual acceptance: pending.
