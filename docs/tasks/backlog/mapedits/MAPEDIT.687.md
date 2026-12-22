---
id: "MAPEDIT.687"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f8c6feaec0b232b67eb713ee396bbd7a"
requested_at: "2026-11-13T21:25:55Z"
closed: "2026-11-14"
---

# MAPEDIT.687 — same here actually, this and eastern rooms are covered

## Request and captured context

```json
{
  "context": {
    "current_room": "114450",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114450"
  },
  "created_at": "2026-11-13T21:25:55Z",
  "description": "same here actually, this and eastern rooms are covered",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f8c6feaec0b232b67eb713ee396bbd7a",
  "rooms": [
    {
      "authored": {
        "centre": [
          279.0,
          -81.0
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
          279.0,
          -81.0,
          0.79738450050354
        ]
      },
      "key": "mume:5758016",
      "map_id": "114450",
      "mmapper_cell": [
        279,
        -81,
        0
      ],
      "name": "Dark Clump of Trees"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed as for 686 (hand reading). Dark Clump of Trees 114450 and 114451 (same words) state `gloom` 0.45 in data/overlays/readings.json (hand entries mume:5758016 and mume:6555151). Undo: drop the two entries. Visual acceptance: pending (not looked at; light only).

## Outcome 2026-11-14 (branch fix/ground-canopy: the class, GroundCanopy)

Same fix as MAPEDIT.686: Dark Clump of Trees 114450 and 114451 are closed woods under the class rule `GroundCanopy`, drawn by `CanopyWood`. They get close-set gnarled trees, 5 crowns overhead that open from above, and gloom 0.55. The hand `gloom` entries are gone from readings.json. Scope and look were decided by Fable, 2026-11-14. Counts and test: see MAPEDIT.686.
