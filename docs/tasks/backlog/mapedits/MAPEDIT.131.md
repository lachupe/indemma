---
id: "MAPEDIT.131"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.131"
owner: "unassigned"
request_id: "bed0c27a922ce70bb8446572b01bc047"
requested_at: "2026-10-26T15:31:51Z"
closed: "2026-11-02"
---

# MAPEDIT.131 — this seems to be a ruin of an old building. So, both cottages north and sort of north east should be

## Request and captured context

```json
{
  "context": {
    "current_room": "108323",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108323"
  },
  "created_at": "2026-10-26T15:31:51Z",
  "description": "this seems to be a ruin of an old building. So, both cottages north and sort of north east should be removed and replaced by some special icon of a ruined building, fitting the architecture. Room 108300 has an entrance to the actual building, i guess",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bed0c27a922ce70bb8446572b01bc047",
  "rooms": [
    {
      "authored": {
        "centre": [
          62.0,
          -79.0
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
          62.0,
          -79.0,
          0.285219937562943
        ]
      },
      "key": "mume:11222818",
      "map_id": "108323",
      "mmapper_cell": [
        62,
        -79,
        0
      ],
      "name": "An Apple-Tree within an Old Ruin"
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
- **Reading**: An Apple-Tree within an Old Ruin 108323: "This was once a great elven building ... the roof is collapsed". The two cottages north (1366, 62,-78) and north-east (1364, 63,-78) were readings_props' `house:timber_cozy@south` from their words "wooden structure to the south" / "A wooden building borders this grassy area to the south": the ruin (and the orchard's old building) itself.
- **Edit** (`readings.json` hand entries): 1366 and 1364 `remove` [`reading:house:timber_cozy@south#0`]; 108323 boundaries stone + side_kinds `ruin_wall` north, east, south (west, the way to the beach, open) and an `add` `ruins` (fallen columns).
- **Result**: the cottages are gone; low broken walls outline the ruin. Modest: no elven-ruin model exists; if the user wants a stronger icon, a Meshy/Tripo ruined elven hall would go on the generation list.
- **Undo**: drop the three readings.json entries.
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

Model request: `building:elven-hall-ruined` (requested) in docs/model-requests.md (2026-11-15)
