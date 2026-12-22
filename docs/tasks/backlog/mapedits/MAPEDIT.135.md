---
id: "MAPEDIT.135"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.135"
owner: "unassigned"
request_id: "58f711704365922423758af9c7c685ec"
requested_at: "2026-10-26T15:37:41Z"
closed: "2026-11-02"
---

# MAPEDIT.135 — this could be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "116236",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116236"
  },
  "created_at": "2026-10-26T15:37:41Z",
  "description": "this could be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "58f711704365922423758af9c7c685ec",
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
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          82.0,
          -81.0,
          1.29110062122345
        ]
      },
      "key": "mume:462952",
      "map_id": "116236",
      "mmapper_cell": [
        80,
        -81,
        -1
      ],
      "name": "Narrow Den"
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
- **Reading**: Narrow Den 116236 ("A broad fissure cuts several feet into the rock ..."), down by a hidden door from Low Hillside 113614, was squeezed under the hillside by the rules' perch `space:low-hillside`.
- **Edit** (spec mapedit128_136): `space:narrow-den` a hand instance, front `113614 down` (a small stairwell Portal in the hillside's cell, under weeds).
- **Undo**: drop space:narrow-den and the low-hillside rejection.
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
