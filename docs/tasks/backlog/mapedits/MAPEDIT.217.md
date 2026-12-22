---
id: "MAPEDIT.217"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b4867706e2e4d2797fe6c1aa1069506"
requested_at: "2026-10-31T13:44:02Z"
closed: "2026-12-12"
---

# MAPEDIT.217 — River Lhun #104369: more depressions right at the river. The land beside the water dips into pits wi

## Request and captured context

```json
{
  "context": {
    "current_room": "104369",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "104369"
  },
  "created_at": "2026-10-31T13:44:02Z",
  "description": "River Lhun #104369: more depressions right at the river. The land beside the water dips into pits with steep faceted walls lower than the riverbank, so the bank acts as a dike holding the river above the land behind it. Seen along the whole spit north of here.\nGENERAL RULE (systemic, not per room): land next to water must never dip below the water level near the shore. Terrain cannot make a dike everywhere; behind a bank the land rises or stays level, it does not fall into a pit. Same family as acf54fb71dda4a529f4ab0d1299ff2eb (#900) and aa59d78bb6f54fbeb709a06690193696 (#238). Fix in the bake (bed carving / bank rule / sheet_beds, see FIX.246), plus a census check: no land point within N of water lower than the adjacent water level.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b4867706e2e4d2797fe6c1aa1069506",
  "rooms": [
    {
      "authored": {
        "centre": [
          62.0,
          -62.0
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
          62.0,
          -62.0,
          0.0
        ]
      },
      "key": "104369",
      "map_id": "104369",
      "mmapper_cell": [
        62,
        -62,
        0
      ],
      "name": "River Lhun"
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

## Batch 2026-10-31

Routed to the water track (BAKE.5, FIX.246): the general rule, no land below the water beside a shore.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.246 (open); stays open until that fix lands.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
