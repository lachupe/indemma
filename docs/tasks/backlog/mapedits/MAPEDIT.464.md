---
id: "MAPEDIT.464"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e5d45234f86df7dd4f7e73efd2bc6653"
requested_at: "2026-11-07T01:47:34Z"
closed: "2026-11-15"
---

# MAPEDIT.464 — this and eastern room should be squeezed as well and placed 1e (and 1n)

## Request and captured context

```json
{
  "context": {
    "current_room": "11580",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11580"
  },
  "created_at": "2026-11-07T01:47:34Z",
  "description": "this and eastern room should be squeezed as well and placed 1e (and 1n)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e5d45234f86df7dd4f7e73efd2bc6653",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -191.0
        ],
        "frame": "space:entrance-of-the-thirsty-ranger-s-inn",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214.0,
          -191.0,
          0.666666626930237
        ]
      },
      "key": "mume:12282911",
      "map_id": "11580",
      "mmapper_cell": [
        216,
        -186,
        0
      ],
      "name": "Humble Workshop"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975 as the later MAPEDIT.494 asked ("move this and eastern room one east"): Humble Workshop 11580 and A Narrow Corridor 11589 one storey over the street at 214,-190 and 215,-190, in full cells (494 took back the squeeze), over Chapman's Lane and the inn. No edit. Undo: drop their lines of tools/place_by_hand/tharbad.json. Visual acceptance: pending.
