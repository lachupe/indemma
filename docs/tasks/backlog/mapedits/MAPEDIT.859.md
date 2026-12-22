---
id: "MAPEDIT.859"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a570547625c3d25486a4a603ff9cfd7"
requested_at: "2026-11-16T21:02:10Z"
closed: "2026-11-18"
---

# MAPEDIT.859 — actually this room and the block east should be moved west by 2 room. Including the upper section

## Request and captured context

```json
{
  "context": {
    "current_room": "8037",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8037"
  },
  "created_at": "2026-11-16T21:02:10Z",
  "description": "actually this room and the block east should be moved west by 2 room. Including the upper section",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a570547625c3d25486a4a603ff9cfd7",
  "rooms": [
    {
      "authored": {
        "centre": [
          392,
          -28
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          392,
          -28,
          -2
        ]
      },
      "key": "mume:10942769",
      "map_id": "8037",
      "mmapper_cell": [
        392,
        -26,
        0
      ],
      "name": "Entrance to the Last Homely Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:02:15.618Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_shift.json, generator beside it; 60 room lines, evidence quotes 855/856/859). 855, 856 and 859 read together: the courtyard block (8007 and all east of the gap, with the storey above: Grand Hallway 111247, Dining Hall, guilds, Great Library, balconies, the river under it) moves 4 cells west, the Entrance column (8037, Stairway 8050 over it, Large Field, Warrior Yard, Ranger's Quarters, Graceful Terrace, Balcony of the Sunset) 2 west. Now Meeting of the Trails 8036 - 8037 - 8007 stand side by side and the Stairway 8050 meets the Grand Hallway 111247 (the three jumps of 3, 3 and 4 cells are gone; geo query box after the apply). Where rows meet: Pet Stand, Large Field, Stables share one cell (quarter, half, quarter; the Entrance Hall 97059's cell is free as it became a legend home, MAPEDIT.858); Bridge Overlook and the first Balcony over the River share a cell; Naril's three rooms go one row north (the street row holds); Path to the Fields stretched to 6 cells so it still meets the Fields 8034. The east (Vineyards, Fields, river path, Hall of Swords, the Entrance Hall miniature 99001) stays: the Waterfall 8030's way north to 8029 grows from 7 to 11 cells ("Eastern side may face the consequences"). Undo: drop the spec's lines. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
