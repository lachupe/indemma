---
id: "MAPEDIT.462"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dffabf64131b3737698dc0c6e9cec8df"
requested_at: "2026-11-07T01:38:35Z"
closed: "2026-12-12"
---

# MAPEDIT.462 — this room should be 1s of the grocery, place it properly

## Request and captured context

```json
{
  "context": {
    "current_room": "11578",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11578"
  },
  "created_at": "2026-11-07T01:38:35Z",
  "description": "this room should be 1s of the grocery, place it properly",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dffabf64131b3737698dc0c6e9cec8df",
  "rooms": [
    {
      "authored": {
        "centre": [
          219.0,
          -198.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          219.0,
          -198.0,
          0.0
        ]
      },
      "key": "mume:7308041",
      "map_id": "11578",
      "mmapper_cell": [
        219,
        -198,
        0
      ],
      "name": "Chapman's Lane"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975 (batch mapedit-1107-tharbad, with MAPEDIT.495 asking the same): Chapman's Lane 11578 stands at 214,-190 in space:tharbad, the cell south of The Grocery 11537 (214,-189) on the street's storey (geo query on main 594d0d6e0). No edit. Undo: drop the 11578 line of tools/place_by_hand/tharbad.json. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11578 Chapman's Lane is a walled enclosure; the grocery 1n of it cannot be told from the pictures.

Look at: check that the grocery building stands directly north

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.462/11578-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.462/11578-side-south.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.462/11578-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.462/11578-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/older-448-480 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
