---
id: "MAPEDIT.626"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "479dc928fdc12e3d59a71c106687876a"
requested_at: "2026-11-13T19:38:26Z"
closed: "2026-11-14"
---

# MAPEDIT.626 — south is full open

## Request and captured context

```json
{
  "context": {
    "current_room": "117224",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117224"
  },
  "created_at": "2026-11-13T19:38:26Z",
  "description": "south is full open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "479dc928fdc12e3d59a71c106687876a",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.0,
          -43.0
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
          215.0,
          -43.0,
          1.13960599899292
        ]
      },
      "key": "fp:3ca787e156ee",
      "map_id": "117224",
      "mmapper_cell": [
        215,
        -43,
        0
      ],
      "name": "Abandoned Ranch"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 117224 south (117221:north|117224:south), a ridge body's side had a walkable gap of 5.40 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.
