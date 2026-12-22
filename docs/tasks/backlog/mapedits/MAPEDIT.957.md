---
id: "MAPEDIT.957"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "300beece9a2e5deb752037b206b230bb"
requested_at: "2026-11-17T21:31:11Z"
closed: "2026-12-12"
---

# MAPEDIT.957 — hobbit home to the north is flickering like crazy too. double terrain

## Request and captured context

```json
{
  "context": {
    "current_room": "117087",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117087"
  },
  "created_at": "2026-11-17T21:31:11Z",
  "description": "hobbit home to the north is flickering like crazy too. double terrain",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "300beece9a2e5deb752037b206b230bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          247,
          -111,
          0
        ]
      },
      "key": "mume:5262204",
      "map_id": "117087",
      "mmapper_cell": [
        247,
        -111,
        0
      ],
      "name": "Tranquil Grassy Park"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:31:19.529Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
