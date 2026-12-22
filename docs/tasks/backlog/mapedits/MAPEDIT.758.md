---
id: "MAPEDIT.758"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "635b8f62babfc2100a1b734708deac24"
requested_at: "2026-11-14T17:02:18Z"
closed: "2026-12-11"
---

# MAPEDIT.758 — use the same dark chapel model here to the east as for the western evil priest

## Request and captured context

```json
{
  "context": {
    "current_room": "103154",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103154"
  },
  "created_at": "2026-11-14T17:02:18Z",
  "description": "use the same dark chapel model here to the east as for the western evil priest",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "635b8f62babfc2100a1b734708deac24",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
          -74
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
          324,
          -74,
          1.03600537776947
        ]
      },
      "key": "mume:4403180",
      "map_id": "103154",
      "mmapper_cell": [
        324,
        -74,
        0
      ],
      "name": "Forest by the Temple Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T17:02:23.915Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user
