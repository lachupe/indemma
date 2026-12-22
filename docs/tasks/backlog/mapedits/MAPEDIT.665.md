---
id: "MAPEDIT.665"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "051c957066915c846769a49da1a12019"
requested_at: "2026-11-13T20:54:58Z"
closed: "2026-11-14"
---

# MAPEDIT.665 — move this room 1s and squeeze with the southern room. Then it will also be easier to tie the rope br

## Request and captured context

```json
{
  "context": {
    "current_room": "3475",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3475"
  },
  "created_at": "2026-11-13T20:54:58Z",
  "description": "move this room 1s and squeeze with the southern room. Then it will also be easier to tie the rope bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "051c957066915c846769a49da1a12019",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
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
          237.0,
          -66.0,
          1.74719774723053
        ]
      },
      "key": "mume:2584324",
      "map_id": "3475",
      "mmapper_cell": [
        237,
        -66,
        0
      ],
      "name": "A Path to an Old Rope Bridge"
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

Fixed (move and squeeze); the bridge's look is MAPEDIT.663. A Path to an Old Rope Bridge 3475 one cell south and squeezed with A Rickety Rope Bridge 3474 in the cell 237,-67: 3475 its north half, 3474 its south half (each 1 by 0.5); the path's south way steps onto the bridge, its west way meets 115022 (MAPEDIT.664), 3474's east way still meets Rickety Old Bridge 3473. Spec tools/place_by_hand/hand_20261114_midgewater_bridge.json, applied. Undo: drop the 3475 and 3474 lines from the spec and apply again. Visual acceptance: pending (no captures taken; heights show after the next bake).
