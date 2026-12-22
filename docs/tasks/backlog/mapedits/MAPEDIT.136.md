---
id: "MAPEDIT.136"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.136"
owner: "unassigned"
request_id: "ac94bbd3bbaad72a371ad141825b4002"
requested_at: "2026-10-26T15:37:58Z"
closed: "2026-11-02"
---

# MAPEDIT.136 — and this room could be a normal room

## Request and captured context

```json
{
  "context": {
    "current_room": "113614",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113614"
  },
  "created_at": "2026-10-26T15:37:58Z",
  "description": "and this room could be a normal room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ac94bbd3bbaad72a371ad141825b4002",
  "rooms": [
    {
      "authored": {
        "centre": [
          82.0,
          -81.0
        ],
        "frame": "space:low-hillside",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          82.0,
          -81.0,
          2.29110050201416
        ]
      },
      "key": "mume:7329358",
      "map_id": "113614",
      "mmapper_cell": [
        82,
        -81,
        0
      ],
      "name": "Low Hillside"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance (2026-10-26):
Batch: MAPEDIT.128-137 (the Grey Havens road batch), branch `claude/mapedit-128-136-havens-road`, one quick gate (see MAPEDIT.128). Captures off screen on arch: `~/mume/storage/mapedit128/` (before = main c515a7520; after*); review page: the batch's picture page.
- **Edit** (spec mapedit128_136): `space:low-hillside` (rule perch S-9) rejected: Low Hillside 113614 is a world room in its own cell; the odd raised square is gone.
- **Undo**: drop the rejection (and space:narrow-den).
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
