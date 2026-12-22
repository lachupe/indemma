---
id: "MAPEDIT.261"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "200340c01322cecab57e994bae6b4eb9"
requested_at: "2026-10-31T23:11:41Z"
closed: "2026-12-16"
---

# MAPEDIT.261 — west look like an exit

## Request and captured context

```json
{
  "context": {
    "current_room": "1469",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1469"
  },
  "created_at": "2026-10-31T23:11:41Z",
  "description": "west look like an exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "200340c01322cecab57e994bae6b4eb9",
  "rooms": [
    {
      "authored": {
        "centre": [
          89.0,
          -91.0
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
          89.0,
          -91.0,
          2.09833550453186
        ]
      },
      "key": "mume:9212263",
      "map_id": "1469",
      "mmapper_cell": [
        89,
        -91,
        0
      ],
      "name": "Small Hills"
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

Not geometry: routed to the closed west side reads as an exit: a side look question (boundaries), left for the user's review. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: sides.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o261): west is dense wood and thicket; reads closed. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: a closed side that looks like an exit, block B4 (open-looking closed sides).

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed; a closed side that reads open-looking is the FIX.568 class (one rule for all closed sides, not a hand edit per room).
