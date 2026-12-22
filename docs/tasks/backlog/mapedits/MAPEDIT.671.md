---
id: "MAPEDIT.671"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8c0cad6164ad2e6d3ad25ecededb1400"
requested_at: "2026-11-13T21:05:46Z"
closed: "2026-11-14"
---

# MAPEDIT.671 — make this and rooms E E N all one instance

## Request and captured context

```json
{
  "context": {
    "current_room": "4598",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4598"
  },
  "created_at": "2026-11-13T21:05:46Z",
  "description": "make this and rooms E E N all one instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8c0cad6164ad2e6d3ad25ecededb1400",
  "rooms": [
    {
      "authored": {
        "centre": [
          234.0,
          -82.0
        ],
        "frame": "space:cellar-of-a-citadel",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:cellar-of-a-citadel",
        "position": [
          234.0,
          -82.0,
          0.0
        ]
      },
      "key": "mume:11465838",
      "map_id": "4598",
      "mmapper_cell": [
        234,
        -82,
        0
      ],
      "name": "Cellar of a Citadel"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Fixed in the spec tools/place_by_hand/hand_20261114_ruined_castles.json: space:cellar-of-a-citadel (Cellar 4598 and, east, east and north, Crypts 4599, 4600, 4601: the four rooms the rule already grouped) is an instance entered by the stair down from 4574 (`display: instance`). Hand site row for it in data/overlays/instances_hand.json (cellar, Dunedain, ruined, recipe stair, open wide stair head). The integrator applies the spec (--force not needed). Undo: drop the entry from the spec and apply again; drop the instances_hand row. Visual acceptance: pending (no bake, no captures).
