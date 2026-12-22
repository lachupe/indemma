---
id: "MAPEDIT.625"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "739bac790442e69171d34ff2c0c87862"
requested_at: "2026-11-13T19:38:14Z"
closed: "2026-11-14"
---

# MAPEDIT.625 — west is full open

## Request and captured context

```json
{
  "context": {
    "current_room": "117223",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117223"
  },
  "created_at": "2026-11-13T19:38:14Z",
  "description": "west is full open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "739bac790442e69171d34ff2c0c87862",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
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
          214.0,
          -43.0,
          1.20032274723053
        ]
      },
      "key": "fp:3593a7155037",
      "map_id": "117223",
      "mmapper_cell": [
        214,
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

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 117223 west (116956:east|117223:west), a ridge body's side had a walkable gap of 4.30 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.
