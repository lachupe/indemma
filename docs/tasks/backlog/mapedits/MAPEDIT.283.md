---
id: "MAPEDIT.283"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a065dd0cc93e28f3f401d2215182db5b"
requested_at: "2026-10-31T23:29:26Z"
closed: "2026-11-15"
---

# MAPEDIT.283 — this should be part of the instance (one to the west)

## Request and captured context

```json
{
  "context": {
    "current_room": "2157",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2157"
  },
  "created_at": "2026-10-31T23:29:26Z",
  "description": "this should be part of the instance (one to the west)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a065dd0cc93e28f3f401d2215182db5b",
  "rooms": [
    {
      "authored": {
        "centre": [
          130.0,
          -88.0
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
          130.0,
          -88.0,
          0.446087002754211
        ]
      },
      "key": "mume:16433962",
      "map_id": "2157",
      "mmapper_cell": [
        126,
        -96,
        0
      ],
      "name": "Dark Pit"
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
