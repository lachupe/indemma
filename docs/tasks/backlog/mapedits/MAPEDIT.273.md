---
id: "MAPEDIT.273"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "398baa9060182087426819236b92b304"
requested_at: "2026-10-31T23:25:33Z"
closed: "2026-11-15"
---

# MAPEDIT.273 — this room and rooms e e n n should also be part of the same instance then

## Request and captured context

```json
{
  "context": {
    "current_room": "2147",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2147"
  },
  "created_at": "2026-10-31T23:25:33Z",
  "description": "this room and rooms e e n n should also be part of the same instance then",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "398baa9060182087426819236b92b304",
  "rooms": [
    {
      "authored": {
        "centre": [
          121.0,
          -92.0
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
          121.0,
          -92.0,
          2.62398099899292
        ]
      },
      "key": "mume:15112153",
      "map_id": "2147",
      "mmapper_cell": [
        121,
        -92,
        0
      ],
      "name": "Temple Ruins"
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

Temple Ruins, Overgrown Valley (the four rooms east, east, north, north), Temple Crypt 2152, the Burial Crypt rooms and Dark Pit 2157 are ONE instance, the rule's space:temple-ruins widened (13 rooms), front Far Downs Pass 2148 south to Temple Ruins 2147, plus a Portal at Ranger Outpost 2163 whose way down enters the Dark Pit. The rule spaces burial-crypt and overgrown-valley are rejected.

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
