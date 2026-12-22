---
id: "MAPEDIT.153"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.153"
owner: "unassigned"
request_id: "e4b8eedc21065836712e3aa11ad21912"
requested_at: "2026-10-26T19:26:58Z"
closed: "2026-11-02"
---

# MAPEDIT.153 — move this room and room 1s about 0.5 room to the east. The two eastern rooms (1e and 1s 1e) should b

## Request and captured context

```json
{
  "context": {
    "current_room": "6762",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6762"
  },
  "created_at": "2026-10-26T19:26:58Z",
  "description": "move this room and room 1s about 0.5 room to the east. The two eastern rooms (1e and 1s 1e) should be squeezed in. Then connection to the norther part of the river will be restored and water will \"flow\" through Cliff Over Bruinen may then also get more contant to the water with its sides",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e4b8eedc21065836712e3aa11ad21912",
  "rooms": [
    {
      "authored": {
        "centre": [
          382.0,
          -73.0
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
          382.0,
          -73.0,
          1.98539137840271
        ]
      },
      "key": "mume:3953941",
      "map_id": "6762",
      "mmapper_cell": [
        382,
        -73,
        0
      ],
      "name": "North Fork of the Bruinen"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): 6762 and 6763 half a cell east; 6974 and 6973 squeezed to half cells between river and cliff; 6760 and 6761 widened half east so 6763's way west still meets. The jump 6981<->6762 (3 cells) is gone: the river runs from the gorge into the North Fork. Undo: drop the spec's lines for 6762, 6763, 6974, 6973, 6760, 6761.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
