---
id: "MAPEDIT.702"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "98065021e2e2a1a4ee97971a9874f180"
requested_at: "2026-11-13T21:43:13Z"
closed: "2026-11-14"
---

# MAPEDIT.702 — there is no need to make this an instance, it might be placed in the world, all rooms to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "5494",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5494"
  },
  "created_at": "2026-11-13T21:43:13Z",
  "description": "there is no need to make this an instance, it might be placed in the world, all rooms to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "98065021e2e2a1a4ee97971a9874f180",
  "rooms": [
    {
      "authored": {
        "centre": [
          305.0,
          -82.0
        ],
        "frame": "space:main-street",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:main-street",
        "position": [
          305.0,
          -82.0,
          0.0
        ]
      },
      "key": "mume:9980567",
      "map_id": "5494",
      "mmapper_cell": [
        305,
        -82,
        0
      ],
      "name": "Village Entrance"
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

The ruined mining village is no instance: the rules' `space:main-street` is rejected by hand (spec
tools/place_by_hand/hand_20261114_main_street.json), so Village Entrance 5494 and all rooms to the west (Main Street
105091 and 5496, the Sagging Shack 5514 north of it, the Sagging Shack 5497 west with its Smuggler's Hideout 5498
stacked under it by the rules, L-4) stand in the world on their MMapper cells, beside Country Path 5499 (the hidden
way east). Every way of them meets (`check`: 0). The found refresh at landing writes the hideout's move (2 entries,
0 flagged).
Undo: drop the rejection line of `space:main-street`. Visual acceptance: pending.
