---
id: "MAPEDIT.674"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a4e46f13e267ae7a74d26331642f9df3"
requested_at: "2026-11-13T21:07:17Z"
closed: "2026-11-20"
---

# MAPEDIT.674 — where are the hills, that SURROUND THIS PLACE

## Request and captured context

```json
{
  "context": {
    "current_room": "104195",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104195"
  },
  "created_at": "2026-11-13T21:07:17Z",
  "description": "where are the hills, that SURROUND THIS PLACE",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a4e46f13e267ae7a74d26331642f9df3",
  "rooms": [
    {
      "authored": {
        "centre": [
          232.0,
          -82.0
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
          232.0,
          -82.0,
          1.96246600151062
        ]
      },
      "key": "mume:14770138",
      "map_id": "104195",
      "mmapper_cell": [
        232,
        -82,
        0
      ],
      "name": "Field of Clover"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): HS.688 in data/overlays/heights_hand.json: Field of Clover 104195 `set_in` on all four sides by at least 3.0, its words "The hills surround this place like the edges of a bowl" (as HS.118's sheltered nook). In the bake of 2026-11-19 the west neighbour South Downs 104177 stood 0.2 under it, north 104194 3.4 and east 4470 4.6 over, the south a rise of 4: the west side was the missing rim. Not proved by a trial (bake input only). Undo: drop HS.688 and bake again. Visual acceptance: pending.
