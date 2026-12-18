---
id: "MAPEDIT.1197"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "505b619ff335cddfab519cf67f1d766c"
requested_at: "2026-11-25T22:45:06Z"
landed: "034d6ad8f045 2026-12-18"
stage: "shots"
branch: "fix/gravel-floor-1217"
stage_note: "landed 2026-12-18; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# MAPEDIT.1197 — hmmm, gravel! we missed this floor type

## Request and captured context

```json
{
  "context": {
    "current_room": "5939",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5939"
  },
  "created_at": "2026-11-25T22:45:06Z",
  "description": "hmmm, gravel! we missed this floor type",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "505b619ff335cddfab519cf67f1d766c",
  "rooms": [
    {
      "authored": {
        "centre": [
          343,
          -82
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          343,
          -82,
          0.525652170181274
        ]
      },
      "key": "mume:5688594",
      "map_id": "5939",
      "mmapper_cell": [
        343,
        -82,
        0
      ],
      "name": "A Gravel-bedded Creek"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:45:12.225Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): block B9 (ground and rock materials from the words: no gravel floor for a creek bed). Not coded here; left open for the Caves session.
