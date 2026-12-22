---
id: "MAPEDIT.460"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de54cf8f3d287a9761d3bcdb0b94378c"
requested_at: "2026-11-07T01:18:34Z"
closed: "2026-11-20"
---

# MAPEDIT.460 — this all is still an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "116555",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116555"
  },
  "created_at": "2026-11-07T01:18:34Z",
  "description": "this all is still an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "de54cf8f3d287a9761d3bcdb0b94378c",
  "rooms": [
    {
      "authored": {
        "centre": [
          242.0,
          -187.0
        ],
        "frame": "space:the-river-bottom",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-river-bottom",
        "position": [
          242.0,
          -187.0,
          -1.0
        ]
      },
      "key": "fp:136a7254e515",
      "map_id": "116555",
      "mmapper_cell": [
        243,
        -187,
        0
      ],
      "name": "Between Two Hulls"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main efbb9f208 (FIX.406): the River Bottom (space:the-river-bottom, 116555 among its rooms) is an instance by hand again; the user confirmed FIX.406 on the retaken pictures of 2026-11-11. No edit. Undo: nothing to undo. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 116555 Between Two Hulls is still drawn as a dark instance box.

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.460/116555-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.460/116555-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.460/116555-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.460/116555-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): no edit. The River Bottom stays an instance: FIX.406 made it one by hand and the user confirmed it on 2026-11-11, and the decisions page prefers an instance. Visual acceptance: pending.
