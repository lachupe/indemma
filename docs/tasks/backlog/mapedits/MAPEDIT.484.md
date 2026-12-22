---
id: "MAPEDIT.484"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a6bb5303e8c45e4e5319132dbdce17d9"
requested_at: "2026-11-07T17:20:01Z"
closed: "2026-11-20"
---

# MAPEDIT.484 — actually this room and eastern room do not need to be squeezed, they should be properly connected to

## Request and captured context

```json
{
  "context": {
    "current_room": "11545",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11545"
  },
  "created_at": "2026-11-07T17:20:01Z",
  "description": "actually this room and eastern room do not need to be squeezed, they should be properly connected to the room south of the northern gate",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a6bb5303e8c45e4e5319132dbdce17d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          209.75,
          -188.0
        ],
        "frame": "space:tharbad",
        "size": [
          0.5,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210.0,
          -188.0,
          0.0
        ]
      },
      "key": "mume:11424899",
      "map_id": "11545",
      "mmapper_cell": [
        209,
        -188,
        0
      ],
      "name": "The Old Tower Street"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: The Old Tower Street 11545 and 11544 are no longer squeezed (11545 two cells long, 11544 one), and 11544 meets Before the North Gate 11540 (the room south of the north gate) east of it (tharbad.json, hand_20261115_tharbad.json). Undo: drop those lines. Visual acceptance: pending.
