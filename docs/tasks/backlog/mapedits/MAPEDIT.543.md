---
id: "MAPEDIT.543"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "c7fa5f82d663be321c5d268b017dae52"
requested_at: "2026-11-09T22:58:28Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "mapedit/me1223-all"
worktree: "mume3d-me1223-opens"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-opens", "branch": "mapedit/me1223-all", "started": "2026-12-23T22:26:23Z"}
---

# MAPEDIT.543 — this is actually a pier

## Request and captured context

```json
{
  "context": {
    "current_room": "99152",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99152"
  },
  "created_at": "2026-11-09T22:58:28Z",
  "description": "this is actually a pier",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c7fa5f82d663be321c5d268b017dae52",
  "rooms": [
    {
      "authored": {
        "centre": [
          298.0,
          -199.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          298.0,
          -199.0,
          -2.0
        ]
      },
      "key": "mume:1032292",
      "map_id": "99152",
      "mmapper_cell": [
        298,
        -203,
        0
      ],
      "name": "Flooded Pier"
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

Worker me-1201d, 2026-12-01 (branch mapedit/places-other-1201): same as MAPEDIT.542: 99152 Flooded Pier has no waterfront reading and its words leave only "a few stone posts and some badly rusted chains" of the pier: the ruined pier's posts from the words are FIX.481's rule; left open for FIX.481.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.481 covers it; this place is in its note of 2026-12-21.
