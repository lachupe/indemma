---
id: "MAPEDIT.948"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9a1a190ed26b04fc1f1d325b71831693"
requested_at: "2026-11-17T20:34:10Z"
closed: "2026-11-20"
---

# MAPEDIT.948 — add this two to the instance south and place the icon properly in the work. it should get a farm ico

## Request and captured context

```json
{
  "context": {
    "current_room": "110311",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110311"
  },
  "created_at": "2026-11-17T20:34:10Z",
  "description": "add this two to the instance south and place the icon properly in the work. it should get a farm icon though. field, two houses or so",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9a1a190ed26b04fc1f1d325b71831693",
  "rooms": [
    {
      "authored": {
        "centre": [
          225,
          -89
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
          225,
          -89,
          2.51103949546814
        ]
      },
      "key": "mume:5844336",
      "map_id": "110311",
      "mmapper_cell": [
        225,
        -89,
        0
      ],
      "name": "Large Farm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:34:15.415Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Large Farm 110311 and the Spacious Barn 110385 join space:large-farmhouse, a hand instance drawn as a farmstead (icon village, the Farmstead_Mannish model, as the Cosy Farmhouse) in the free cell (220,-89) south of Rocky Valley 110310 (front 110310 south) and east of Rocky Slope 110312. Spec tools/place_by_hand/hand_20261119_large_farm.json. Undo: drop the space entry from the spec and apply again (--force). Visual acceptance: pending.
