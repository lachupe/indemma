---
id: "MAPEDIT.503"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "556d68becf7c8abccec666a07e102978"
requested_at: "2026-11-07T17:39:37Z"
closed: "2026-11-20"
---

# MAPEDIT.503 — the room to the south is broken, it is rendering as transparent. May be room 99390 may be drawn belo

## Request and captured context

```json
{
  "context": {
    "current_room": "99390",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99390"
  },
  "created_at": "2026-11-07T17:39:37Z",
  "description": "the room to the south is broken, it is rendering as transparent. May be room 99390 may be drawn below it, i do not know. It really is below it, the question is only how to draw it.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "556d68becf7c8abccec666a07e102978",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -75.0
        ],
        "frame": "space:thorny-cavern",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:thorny-cavern",
        "position": [
          280.0,
          -75.0,
          0.0
        ]
      },
      "key": "mume:14255637",
      "map_id": "99390",
      "mmapper_cell": [
        278,
        -71,
        0
      ],
      "name": "A Dark and Muddy Culvert"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: MAPEDIT.689's later word made A Dark and Muddy Culvert 99390 and Thorny Cavern 99388 one cave instance entered north from Thorny Brush 5213 (spec tools/place_by_hand/hand_20261114_thorny_cavern.json, no drift), which replaces drawing 99390 a storey under the road. No edit. Undo: nothing. Visual acceptance: pending.
