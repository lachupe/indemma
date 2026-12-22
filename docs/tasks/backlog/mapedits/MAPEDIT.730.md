---
id: "MAPEDIT.730"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a572630f1320b8c4eec096a53ef6c8c9"
requested_at: "2026-11-14T16:04:12Z"
closed: "2026-12-12"
---

# MAPEDIT.730 — the floor is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "5096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5096"
  },
  "created_at": "2026-11-14T16:04:12Z",
  "description": "the floor is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a572630f1320b8c4eec096a53ef6c8c9",
  "rooms": [
    {
      "authored": {
        "centre": [
          267,
          -84
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          267,
          -84,
          -1
        ]
      },
      "key": "mume:2215798",
      "map_id": "5096",
      "mmapper_cell": [
        267,
        -85,
        0
      ],
      "name": "The Dungeon"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:04:17.892Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f5096.png`): The Dungeon has its cobbled floor (FIX.480). Looks fixed;
waits for the user's look.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
