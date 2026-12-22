---
id: "MAPEDIT.144"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.144"
owner: "unassigned"
request_id: "ebeed17e3f7e3cda65acf8ce3f675a7e"
requested_at: "2026-10-26T16:32:51Z"
closed: "2026-11-28"
---

# MAPEDIT.144 — make this an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "119627",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119627"
  },
  "created_at": "2026-10-26T16:32:51Z",
  "description": "make this an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ebeed17e3f7e3cda65acf8ce3f675a7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          368.0,
          -150.0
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
          368.0,
          -150.0,
          15.3260869979858
        ]
      },
      "key": "mume:367357",
      "map_id": "119627",
      "mmapper_cell": [
        368,
        -150,
        0
      ],
      "name": "Bear Den"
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

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): already an instance by hand on main (space:bear-den-redhorn, tools/place_by_hand/mapedit106_bear_den.json): the Bear Den 119627 stands as a one-room instance, its door south of The Redhorn Pass 15158 (portal 0.44 at 368,-150.7); the batch trial shows it so and changes nothing. Undo: drop that spec's lines. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already an instance by hand on main (space:bear-den-redhorn, mapedit106_bear_den.json); nothing to add. Not staged.

Capture rooms: 119627
