---
id: "MAPEDIT.142"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.142"
owner: "unassigned"
request_id: "49dbcc55203b5a7431bd34dec69d6566"
requested_at: "2026-10-26T16:29:06Z"
closed: "2026-11-28"
---

# MAPEDIT.142 — make the bridge narrower. Possibly raise a ticket - to make rooms able to scale in one direction and

## Request and captured context

```json
{
  "context": {
    "current_room": "118738",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118738"
  },
  "created_at": "2026-10-26T16:29:06Z",
  "description": "make the bridge narrower. Possibly raise a ticket - to make rooms able to scale in one direction and thus make them more narrow (bridges) and also make the player and mobs area narrower",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "49dbcc55203b5a7431bd34dec69d6566",
  "rooms": [
    {
      "authored": {
        "centre": [
          360.0,
          -141.0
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
          360.0,
          -141.0,
          13.634521484375
        ]
      },
      "key": "mume:1275396",
      "map_id": "118738",
      "mmapper_cell": [
        360,
        -141,
        0
      ],
      "name": "Weathered Narrow Bridge"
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

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): the bridge 118738 is already narrowed by hand on main (size 0.5 wide x 1 deep, tools/place_by_hand/mapedit142_147_redhorn_west.json), the batch trial shows it at 360,-141 at that size. Left: rooms that scale in one direction only, and a narrower player and mobs area on bridges (feature, code: a per-axis room scale; the ticket is the request for it). Undo: drop that spec's line. Visual acceptance: pending.
Follow-up 2026-11-08: the per-axis room scale and the narrower walkable area are filed as FEAT.208.

Capture rooms: 118738
