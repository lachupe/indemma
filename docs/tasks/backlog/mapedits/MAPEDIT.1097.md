---
id: "MAPEDIT.1097"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "992cf8ad6eb9109602dcd792d921839d"
requested_at: "2026-11-19T23:38:12Z"
closed: "2026-12-12"
---

# MAPEDIT.1097 — the green shit as exit separator is still there. Exit south. Please, just hide, replace or remove it

## Request and captured context

```json
{
  "context": {
    "current_room": "110597",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110597"
  },
  "created_at": "2026-11-19T23:38:12Z",
  "description": "the green shit as exit separator is still there. Exit south. Please, just hide, replace or remove it all over the map!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "992cf8ad6eb9109602dcd792d921839d",
  "rooms": [
    {
      "authored": {
        "centre": [
          59,
          -89.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          59,
          -89,
          1.48947012424469
        ]
      },
      "key": "fp:28bdf205df8c",
      "map_id": "110597",
      "mmapper_cell": [
        60,
        -93,
        0
      ],
      "name": "Atop a Stone Pile"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:38:26.275Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): the green exit separator: the class is FEAT.91; fixed with it.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the green bank as a separator on a closed side is block B4 (FIX.546's class, broken at the user's look 11-20); a rule in the side code, not a hand line.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
