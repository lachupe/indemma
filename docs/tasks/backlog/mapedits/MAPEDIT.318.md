---
id: "MAPEDIT.318"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "18f937bd9ed73264377b228223ba77fd"
requested_at: "2026-11-01T00:12:06Z"
closed: "2026-11-15"
---

# MAPEDIT.318 — this room is sort of a bridge. you may even probably make it one

## Request and captured context

```json
{
  "context": {
    "current_room": "5158",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5158"
  },
  "created_at": "2026-11-01T00:12:06Z",
  "description": "this room is sort of a bridge. you may even probably make it one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "18f937bd9ed73264377b228223ba77fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -75.0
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
          280.0,
          -75.0,
          0.864894688129425
        ]
      },
      "key": "mume:4188992",
      "map_id": "5158",
      "mmapper_cell": [
        280,
        -75,
        0
      ],
      "name": "Old East Road"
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

Group D: made a bridge without code, like a hand reading: data/overlays/readings.json `mume:4188992` adds `bridge@east` (curated, MAPEDIT.318 note), and data/props/bridges.json gets its catalogue row (kind plank, role span; the plank count 32 -> 33), which tests/test_bridge_catalogue.py requires; that test passes. The room has no description of its own to read, so material is unstated. The culvert 99390 lies under it. Undo: remove those two entries. Visual: D/5158-play.png shows a plank deck on the road.

## Result (2026-11-01, batch 2026-11-01)

The culvert 99390 and Thorny Cavern 99388 (the only cavern rooms; nothing further behind them) are now the cave instance
`space:thorny-cavern`, front `map:5213 north`: the door is drawn on 5213's north side, in the south half of the road
room 5158's cell (Portal at 280,-75.25, size 1x0.5), going down; 99384's down way is a side door (`look: none`).
HS.111-113 (data/overlays/heights_hand.json): the road rooms 5158, 5157, 5159 stand above 5213, 5212, 97467 by at least
4 (storey false). Spec: tools/place_by_hand/hand_20261101_east_road.json. The space entry and the two room `local` lines were written
by hand with write_layer() (the arrow:A039 position lines stay; the layer refused them), no `--force` of a space.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
