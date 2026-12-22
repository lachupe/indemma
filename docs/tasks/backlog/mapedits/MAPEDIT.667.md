---
id: "MAPEDIT.667"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "78cc5585b2f794d35b8e95859d0404ca"
requested_at: "2026-11-13T20:57:41Z"
closed: "2026-11-14"
---

# MAPEDIT.667 — the empty space to the current 1W and 2W should be hills

## Request and captured context

```json
{
  "context": {
    "current_room": "4920",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4920"
  },
  "created_at": "2026-11-13T20:57:41Z",
  "description": "the empty space to the current 1W and 2W should be hills",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "78cc5585b2f794d35b8e95859d0404ca",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
          -65.0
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
          237.0,
          -65.0,
          2.09324049949646
        ]
      },
      "key": "mume:14441248",
      "map_id": "4920",
      "mmapper_cell": [
        237,
        -65,
        0
      ],
      "name": "A Trail along the Hills"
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

Fixed (hand land). The empty cells one and two west of 4920 (236,-65 and 235,-65) are hills: hand summits LH.46 (about 12, a little under the tree's hill 4925) and LH.47 (about 11) in data/overlays/land_hand.json, rounded skirts down to the rooms round them. Undo: drop LH.46 and LH.47 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
