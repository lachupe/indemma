---
id: "MAPEDIT.139"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.139"
owner: "unassigned"
request_id: "00a2ab9a12d5cf9cf3a7b7d3326fdce5"
requested_at: "2026-10-26T16:22:40Z"
closed: "2026-11-15"
---

# MAPEDIT.139 — this room and the room N of it should be placed next to the rooms below it. There is space 1 east of

## Request and captured context

```json
{
  "context": {
    "current_room": "15238",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15238"
  },
  "created_at": "2026-10-26T16:22:40Z",
  "description": "this room and the room N of it should be placed next to the rooms below it. There is space 1 east of each room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "00a2ab9a12d5cf9cf3a7b7d3326fdce5",
  "rooms": [
    {
      "authored": {
        "centre": [
          374.0,
          -145.0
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
          374.0,
          -145.0,
          24.144021987915
        ]
      },
      "key": "mume:10128951",
      "map_id": "15238",
      "mmapper_cell": [
        374,
        -145,
        0
      ],
      "name": "Mountain Trail"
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

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Done earlier, without a note here: commit 4341aaa95 (MAPEDIT.138-140, place_by_hand apply) put Mountain Trail 15238 and A Trail at the Slope beside the rooms they join (A Trail at the Slope directly north of 15236, Mountain Trail directly east of 15237); the lines with evidence MAPEDIT.139 are in data/overlays/layout_hand.json on origin/main 4bf449eb8. Undo: drop those lines. Status needs-verification until the user's look.
