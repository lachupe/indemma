---
id: "MAPEDIT.112"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.112"
owner: "unassigned"
request_id: "4e9bee43ed68d756b5e1ac157132574c"
requested_at: "2026-10-25T21:23:46Z"
closed: "2026-11-02"
---

# MAPEDIT.112 — in this room also south and east are below water level and exits south and east seem passable.

## Request and captured context

```json
{
  "context": {
    "current_room": "6983",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6983"
  },
  "created_at": "2026-10-25T21:23:46Z",
  "description": "in this room also south and east are below water level and exits south and east seem passable.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4e9bee43ed68d756b5e1ac157132574c",
  "rooms": [
    {
      "authored": {
        "centre": [
          385.0,
          -71.0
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
          385.0,
          -71.0,
          2.22995662689209
        ]
      },
      "key": "mume:15531138",
      "map_id": "6983",
      "mmapper_cell": [
        385,
        -71,
        0
      ],
      "name": "North Bruinen"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Partly fixed by the closed-sides fix (FIX.296, 2026-10-26): 6983 south 0 -> 12 rock masses. Left: 6983 east still draws nothing (boundary kind "none" from MapPresentation's side kind, not the rim rule).

## Status 2026-10-26 late (branch claude/blank-sides-water-edges-15d9d5)

6983 east: the cause was the one-way 7063 west -> 6983. A neighbour's one-way opened the side from both rooms. Rule (MapPresentation.water_one_way()): a
way off the land into water with no way back leaves the water's side closed, and its closed copy is the one shown (MapWindow.water_bank_shown()).
Census (tools/rim_rocks_census.gd --rooms): 6983 east 0 -> 18 rock masses. Test: rim_rule_smoke (one-way). Captures on arch: /home/db/mume/storage/tmp/blank-sides/before, after-client.
Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
