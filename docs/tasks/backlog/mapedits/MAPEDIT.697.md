---
id: "MAPEDIT.697"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e8909ff48bbfa4db6160195e2999d81"
requested_at: "2026-11-13T21:36:45Z"
closed: "2026-11-14"
---

# MAPEDIT.697 — why is there open walls to the west and south? Add all this rooms to the instance up. THis and all r

## Request and captured context

```json
{
  "context": {
    "current_room": "5424",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5424"
  },
  "created_at": "2026-11-13T21:36:45Z",
  "description": "why is there open walls to the west and south? Add all this rooms to the instance up. THis and all rooms down",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9e8909ff48bbfa4db6160195e2999d81",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -81.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          296.0,
          -83.0,
          0.223760187625885
        ]
      },
      "key": "mume:9553324",
      "map_id": "5424",
      "mmapper_cell": [
        296,
        -86,
        0
      ],
      "name": "A Stone Staircase"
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

The three Stone Staircases 5424, 5425, 5426 ("this and all rooms down") are rooms of the cave's instance up
(`space:a-hollow-ridge`), laid as a stair (698), spec tools/place_by_hand/hand_20261114_hollow_ridge.json. Not done here: "why is there open walls to the west and
south?" is the class of FIX.496 (a side drawn open where the room has no exit); these rooms have no exit N E W S but
5426's west way, so their sides close once FIX.496 lands.
Undo: take map:5424-5426 out of the instance's rooms and drop their lines. Visual acceptance: pending.
