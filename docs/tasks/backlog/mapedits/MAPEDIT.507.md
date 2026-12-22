---
id: "MAPEDIT.507"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "259af55ebe61ff5b7ad2258c0a72f505"
requested_at: "2026-11-07T17:43:19Z"
closed: "2026-12-12"
---

# MAPEDIT.507 — why is this room not on the same level as room to the west and not rendered?

## Request and captured context

```json
{
  "context": {
    "current_room": "17493",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17493"
  },
  "created_at": "2026-11-07T17:43:19Z",
  "description": "why is this room not on the same level as room to the west and not rendered?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "259af55ebe61ff5b7ad2258c0a72f505",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -132.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          184.0,
          -132.0,
          0.0
        ]
      },
      "key": "mume:7621998",
      "map_id": "17493",
      "mmapper_cell": [
        185,
        -132,
        0
      ],
      "name": "The Ventilation Room"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Ventilation Room (17493) on the storey of the Tunnel Intersection (17492, west of it), the south half of (184,-132) in the Catacombs. Undo: drop the line. Visual acceptance: pending.

Capture rooms: 17493

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
