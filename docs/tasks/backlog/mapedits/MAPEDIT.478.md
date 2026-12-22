---
id: "MAPEDIT.478"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5e01eac892401528be8c2a1b6447dea0"
requested_at: "2026-11-07T17:16:05Z"
closed: "2026-12-12"
---

# MAPEDIT.478 — this room has a roof of the underlying house drawn on top of it, it interferes with this rooms rende

## Request and captured context

```json
{
  "context": {
    "current_room": "11524",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11524"
  },
  "created_at": "2026-11-07T17:16:05Z",
  "description": "this room has a roof of the underlying house drawn on top of it, it interferes with this rooms rendering",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5e01eac892401528be8c2a1b6447dea0",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
          -193.0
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
          214.0,
          -193.0,
          0.0
        ]
      },
      "key": "mume:7993036",
      "map_id": "11524",
      "mmapper_cell": [
        214,
        -193,
        0
      ],
      "name": "The Black Moon Street"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975 with MAPEDIT.479: the Warehouse 11601 and its loft 11605, whose roof stood through The Black Moon Street 11524, are an instance of their own (space:warehouse, display instance), so no roof is drawn under the street. No edit. Undo: drop space:warehouse's display in tools/place_by_hand/tharbad.json. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11524 Black Moon Street: a small timber house roof still stands in the middle of the street in front of the player.

Look at: 11524-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.478/11524-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.478/11524-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.478/11524-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.478/11524-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/older-448-480 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.
