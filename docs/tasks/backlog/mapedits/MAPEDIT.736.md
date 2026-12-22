---
id: "MAPEDIT.736"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "153d763055ea408739e61e3c96a3e05a"
requested_at: "2026-11-14T16:13:00Z"
closed: "2026-12-12"
---

# MAPEDIT.736 — floor is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "5405",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5405"
  },
  "created_at": "2026-11-14T16:13:00Z",
  "description": "floor is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "153d763055ea408739e61e3c96a3e05a",
  "rooms": [
    {
      "authored": {
        "centre": [
          298,
          -82
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          298,
          -82,
          0
        ]
      },
      "key": "mume:12482249",
      "map_id": "5405",
      "mmapper_cell": [
        298,
        -82,
        0
      ],
      "name": "A Hollowed-out Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:13:05.849Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f5405.png`): the Hollowed-out Ridge has a dark cave floor (FIX.480).
Looks fixed; a pale sloped wedge shows at its south-west corner (not traced). Waits for the user's look.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
