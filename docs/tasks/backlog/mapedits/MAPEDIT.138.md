---
id: "MAPEDIT.138"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.138"
owner: "unassigned"
request_id: "0c3cc0fd4a85c4ace1df29b9c43e2686"
requested_at: "2026-10-26T16:20:51Z"
closed: "2026-11-28"
---

# MAPEDIT.138 — this one should be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "119158",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119158"
  },
  "created_at": "2026-10-26T16:20:51Z",
  "description": "this one should be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0c3cc0fd4a85c4ace1df29b9c43e2686",
  "rooms": [
    {
      "authored": {
        "centre": [
          383.0,
          -139.0
        ],
        "frame": "space:a-dry-cave-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          383.0,
          -139.0,
          26.9293479919434
        ]
      },
      "key": "mume:3617534",
      "map_id": "119158",
      "mmapper_cell": [
        383,
        -139,
        0
      ],
      "name": "A Dry Cave"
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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): already an instance by hand on main (space:a-dry-cave-2, tools/place_by_hand/mapedit138_141_caradhras.json): A Dry Cave 119158 stands as a one-room door instance beside A Ravine 119157; the batch trial shows it so (display portal) and changes nothing. Undo: drop that spec's lines. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already an instance by hand on main (space:a-dry-cave-2, mapedit138_141_caradhras.json); nothing to add. Not staged.

Capture rooms: 119158
