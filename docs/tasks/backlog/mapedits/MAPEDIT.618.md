---
id: "MAPEDIT.618"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bfec830172a2ccc6a468ad66b7e52eaf"
requested_at: "2026-11-13T19:29:51Z"
closed: "2026-11-14"
---

# MAPEDIT.618 — the entrance north stands outside of the room at the moment. Place it actually in THIS room, plus ad

## Request and captured context

```json
{
  "context": {
    "current_room": "116935",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116935"
  },
  "created_at": "2026-11-13T19:29:51Z",
  "description": "the entrance north stands outside of the room at the moment. Place it actually in THIS room, plus add this room to the instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bfec830172a2ccc6a468ad66b7e52eaf",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -37.0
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
          213.0,
          -37.0,
          1.31751024723053
        ]
      },
      "key": "mume:7902471",
      "map_id": "116935",
      "mmapper_cell": [
        209,
        -40,
        0
      ],
      "name": "Gates of a Ruined Castle"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

Gates of a Ruined Castle 116935 is a room of the ruined castle's instance (space:dark-entryway), entered north from the Decaying Drawbridge 116934; the gate fills the cell the room stood in (213,-37), facing the drawbridge, no longer outside the room. Undo: drop the space entry space:dark-entryway from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) (its front, add and the 116934 north portal) and apply it again. Visual acceptance: pending.
