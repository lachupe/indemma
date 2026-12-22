---
id: "MAPEDIT.317"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dee08f5bbbb5be761ec3e06e56f84ef6"
requested_at: "2026-11-01T00:11:36Z"
closed: "2026-11-15"
---

# MAPEDIT.317 — place this and the southern room below the actual room above

## Request and captured context

```json
{
  "context": {
    "current_room": "99388",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99388"
  },
  "created_at": "2026-11-01T00:11:36Z",
  "description": "place this and the southern room below the actual room above",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dee08f5bbbb5be761ec3e06e56f84ef6",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -74.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          280.0,
          -74.0,
          -0.139347851276398
        ]
      },
      "key": "mume:12844686",
      "map_id": "99388",
      "mmapper_cell": [
        278,
        -70,
        0
      ],
      "name": "Thorny Cavern"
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

## Batch 2026-11-01

Group D: no change needed. Thorny Cavern 99388 is already a storey below Thorny Brush 99384 (280,-74,-1; its way up leads to it) and its southern room, the Dark and Muddy Culvert 99390, at (280,-75,-1) under Old East Road 5158, both by hand since arrow census A039 (2026-10-10). Verified with geo; nothing written. If the user meant another room above, say which.

## Result (2026-11-01, batch 2026-11-01)

The culvert 99390 and Thorny Cavern 99388 (the only cavern rooms; nothing further behind them) are now the cave instance
`space:thorny-cavern`, front `map:5213 north`: the door is drawn on 5213's north side, in the south half of the road
room 5158's cell (Portal at 280,-75.25, size 1x0.5), going down; 99384's down way is a side door (`look: none`).
HS.111-113 (data/overlays/heights_hand.json): the road rooms 5158, 5157, 5159 stand above 5213, 5212, 97467 by at least
4 (storey false). Spec: tools/place_by_hand/hand_20261101_east_road.json. The space entry and the two room `local` lines were written
by hand with write_layer() (the arrow:A039 position lines stay; the layer refused them), no `--force` of a space.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
