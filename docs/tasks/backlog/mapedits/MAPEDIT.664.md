---
id: "MAPEDIT.664"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "02aec0632d815f6c79897925b59b3e44"
requested_at: "2026-11-13T20:54:24Z"
closed: "2026-11-14"
---

# MAPEDIT.664 — move this room 1s

## Request and captured context

```json
{
  "context": {
    "current_room": "115022",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115022"
  },
  "created_at": "2026-11-13T20:54:24Z",
  "description": "move this room 1s",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "02aec0632d815f6c79897925b59b3e44",
  "rooms": [
    {
      "authored": {
        "centre": [
          236.0,
          -66.0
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
          236.0,
          -66.0,
          1.69879412651062
        ]
      },
      "key": "mume:554947",
      "map_id": "115022",
      "mmapper_cell": [
        236,
        -66,
        0
      ],
      "name": "A Trail near the River"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Fixed. A Trail near the River 115022 one cell south, 236,-66 to 236,-67 (an empty cell): its west way now meets Trail around the Hills 3477 across the side, its east way A Path to an Old Rope Bridge 3475 (moved beside it, MAPEDIT.665). Spec tools/place_by_hand/hand_20261114_midgewater_bridge.json, applied. Undo: drop the 115022 line from the spec and apply again (or drop its lines tagged hand-20261114-midgewater-bridge from data/overlays/layout_hand.json). Visual acceptance: pending (no captures taken; heights show after the next bake).
