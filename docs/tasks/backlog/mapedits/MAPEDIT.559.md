---
id: "MAPEDIT.559"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4088ce043b77f383984543dc086e927a"
requested_at: "2026-11-09T23:18:11Z"
closed: "2026-12-12"
---

# MAPEDIT.559 — the room description explicitely states - surroinded by densely packed trees. And I see exacly ONE t

## Request and captured context

```json
{
  "context": {
    "current_room": "118365",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118365"
  },
  "created_at": "2026-11-09T23:18:11Z",
  "description": "the room description explicitely states - surroinded by densely packed trees. And I see exacly ONE tree",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4088ce043b77f383984543dc086e927a",
  "rooms": [
    {
      "authored": {
        "centre": [
          365.0,
          -114.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          365.0,
          -114.0,
          1.57778537273407
        ]
      },
      "key": "mume:2157761",
      "map_id": "118365",
      "mmapper_cell": [
        365,
        -114,
        0
      ],
      "name": "Protected Glade"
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

## Fable review note, 2026-11-11

Waits for land cover from the reading (FEAT.196; forest rooms are in the v2 reading).

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
