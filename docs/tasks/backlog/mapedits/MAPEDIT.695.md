---
id: "MAPEDIT.695"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b5f615abbf269aa85b2114fc4862e640"
requested_at: "2026-11-13T21:33:50Z"
closed: "2026-11-14"
---

# MAPEDIT.695 — i think it should be possible to move this room and all rooms to the west (plus on to the north) whe

## Request and captured context

```json
{
  "context": {
    "current_room": "5412",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5412"
  },
  "created_at": "2026-11-13T21:33:50Z",
  "description": "i think it should be possible to move this room and all rooms to the west (plus on to the north) where they belong, next to the eastern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b5f615abbf269aa85b2114fc4862e640",
  "rooms": [
    {
      "authored": {
        "centre": [
          301.0,
          -85.0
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
          301.0,
          -85.0,
          0.92900812625885
        ]
      },
      "key": "mume:13525652",
      "map_id": "5412",
      "mmapper_cell": [
        301,
        -85,
        0
      ],
      "name": "Rocky Slope"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

Rocky Slope 5412 stands directly west of Rolling Plains 5413 (its way east; 5413: "To the west, the ground rises to
what appears to be an overlook"), at (299,-82); the rooms to the west and on to the north keep MMapper's shape, moved 2
west and 3 north into the cells the cave left when it became an instance: Stony Plateau 5411 (298,-82), 5410 (297,-82),
A Wide Plateau 5408 (296,-82), Ledge Overlooking a Settlement 5409 (295,-82), A Small Levee 5407 (296,-81, under the
Rocky Gully 5399). World positions, spec tools/place_by_hand/hand_20261114_hollow_ridge.json. Heights untouched (the land's).
Undo: drop the six position lines of the spec (5407-5412). Visual acceptance: pending.
