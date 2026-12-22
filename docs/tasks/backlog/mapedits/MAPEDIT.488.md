---
id: "MAPEDIT.488"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "123ec7fcb7a7f4efb95cff52c359d448"
requested_at: "2026-11-07T17:23:51Z"
closed: "2026-11-20"
---

# MAPEDIT.488 — no need squeezing this room with the northern one

## Request and captured context

```json
{
  "context": {
    "current_room": "11668",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11668"
  },
  "created_at": "2026-11-07T17:23:51Z",
  "description": "no need squeezing this room with the northern one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "123ec7fcb7a7f4efb95cff52c359d448",
  "rooms": [
    {
      "authored": {
        "centre": [
          230.0,
          -191.125
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          0.75
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          230.0,
          -191.0,
          0.5
        ]
      },
      "key": "fp:85a7b0d842fa",
      "map_id": "11668",
      "mmapper_cell": [
        225,
        -192,
        0
      ],
      "name": "A Storage Cave"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): A Storage Cave 11668 is a full cell (hand_20261107_tharbad_sewers.json, as before); new: A Deserted Cave 11669 north of it fills the half cell left between it and A Dark Niche 11637 (1 x 1.25), so their way meets without a gap (hand_20261119_tharbad.json). Undo: drop the 11669 line and apply. Visual acceptance: pending.
