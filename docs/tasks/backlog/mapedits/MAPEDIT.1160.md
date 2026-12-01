---
id: "MAPEDIT.1160"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "04ef85598698397136b0e6d5c3110345"
requested_at: "2026-11-23T00:14:41Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1160 — this should be the dip in the forest, not a high point

## Request and captured context

```json
{
  "context": {
    "current_room": "111679",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111679"
  },
  "created_at": "2026-11-23T00:14:41Z",
  "description": "this should be the dip in the forest, not a high point",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "04ef85598698397136b0e6d5c3110345",
  "rooms": [
    {
      "authored": {
        "centre": [
          598,
          -71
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
          598,
          -71,
          5.3617525100708
        ]
      },
      "key": "mume:1394249",
      "map_id": "111679",
      "mmapper_cell": [
        598,
        -71,
        0
      ],
      "name": "Dip in the Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:14:46.967Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: land reading: a dip, not a high point; judge together with 1161

## Outcome (2026-11-23)

Branch mapedit/emyn-terrain: 111679 at 15.0, below its exits 111678 (21.0) and 111680 (17.1). Undo: delete its height statements.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): already on main (HS.753/HS.754, held in the bake of 2026-11-29: Dip in the Forest 111679 at 15.0, under its exits 111678 at 21.0 and 111680 at 17.2). Nothing new to do in this batch; waits for the user's look.
