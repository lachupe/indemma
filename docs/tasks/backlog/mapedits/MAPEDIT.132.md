---
id: "MAPEDIT.132"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.132"
owner: "unassigned"
request_id: "6d2a7815d1ca5633c71b8b339d3ff9bf"
requested_at: "2026-10-26T15:33:34Z"
closed: "2026-11-02"
---

# MAPEDIT.132 — somehow there is an exit and a door north, but they are not shown. Are this two different instances?

## Request and captured context

```json
{
  "context": {
    "current_room": "1129",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1129"
  },
  "created_at": "2026-10-26T15:33:34Z",
  "description": "somehow there is an exit and a door north, but they are not shown. Are this two different instances? Then they should be merged together",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6d2a7815d1ca5633c71b8b339d3ff9bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          59.0,
          -80.0
        ],
        "frame": "space:tunnel-s-end",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-watery-cave",
        "position": [
          59.0,
          -80.0,
          0.0
        ]
      },
      "key": "mume:13577372",
      "map_id": "1129",
      "mmapper_cell": [
        59,
        -80,
        0
      ],
      "name": "A Damp Passage"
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
- **Reading**: A Damp Passage 1129 north -> A Slimy Tunnel 1128 is a door; the way back (1128 south) is a door flagged HIDDEN without NO_MATCH, so both faces were built as the wall (1128 built the shared side as a secret slab). The places were one instance already: `space:tunnel-s-end` was the rules' cave nested as a miniature in `space:a-watery-cave`, which already lists its six rooms.
- **Edit**: code: a hand field `one_sided_doors` (OverlaySchema, KEYED_FIELDS; `MapPresentation.one_sided_face()` / `door_entry(..., overlay)`, callers pass the overlay) drawing such a door as the map's one-sided secrets (wall from 1128, door from 1129); `readings.json` mume:7587653 `one_sided_doors.south`. `space:tunnel-s-end` rejected (layer by hand; harlond.json spec updated to match).
- **Result**: 1129 shows its door north; layout of the rooms unchanged (space_dump).
- **Undo**: drop the readings.json entry; put back tunnel-s-end's FIX.70 entry (harlond.json at the commit before).
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
