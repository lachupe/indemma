---
id: "MAPEDIT.258"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-258"
request_id: "0a2e68ad704f5576879e26a84075e556"
requested_at: "2026-10-31T23:07:50Z"
implementers: ["3e61842e-db1f-42a2-aa45-ac94872de9fd", "mapedit-258"]
stage: "in-progress"
branch: "claude/mapedit-258-fba417"
worktree: "mapedit-258-fba417"
assignment: {"session": "3e61842e-db1f-42a2-aa45-ac94872de9fd", "name": "mapedit-258", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-258-fba417", "branch": "claude/mapedit-258-fba417", "started": "2026-12-23T19:50:42Z"}
---

# MAPEDIT.258 — again, rocks in front of the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "110558",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110558"
  },
  "created_at": "2026-10-31T23:07:50Z",
  "description": "again, rocks in front of the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0a2e68ad704f5576879e26a84075e556",
  "rooms": [
    {
      "authored": {
        "centre": [
          54.0,
          -88.0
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
          54.0,
          -88.0,
          0.414508312940598
        ]
      },
      "key": "mume:6630645",
      "map_id": "110558",
      "mmapper_cell": [
        54,
        -88,
        0
      ],
      "name": "Field above a River"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.169 (no rocks on ways). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.169.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.169 covers it; this place is in its note of 2026-12-21.
