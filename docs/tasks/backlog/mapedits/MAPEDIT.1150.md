---
id: "MAPEDIT.1150"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c00f6d05a42775786f34625723d70d7f"
requested_at: "2026-11-20T15:00:36Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1150 — hidden cellar has no walls. miniature issue?

## Request and captured context

```json
{
  "context": {
    "current_room": "9175",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9175"
  },
  "created_at": "2026-11-20T15:00:36Z",
  "description": "hidden cellar has no walls. miniature issue?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c00f6d05a42775786f34625723d70d7f",
  "rooms": [
    {
      "authored": {
        "centre": [
          482,
          -66
        ],
        "frame": "space:flimsy-hut",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "",
        "position": [
          481,
          -68,
          1.63213312625885
        ]
      },
      "key": "mume:10147758",
      "map_id": "9175",
      "mmapper_cell": [
        483,
        -66,
        -1
      ],
      "name": "A Hidden Cellar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a89befff",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T18:21:27.261Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: E. Indoor rooms (route: map-edit batch, interiors)
Note: no walls in the cellar; possibly a miniature fault

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Now it's sinking the player in some grey mass. Make lower room an instance then. this room actually

## Root cause (2026-12-02)

Covered by FIX.791, FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
