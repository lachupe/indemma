---
id: "MAPEDIT.1123"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c7dcc51346310a04ab74f6370ef03dd2"
requested_at: "2026-11-20T00:28:39Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1123 — rocks lie to the east and seem like they block the exit

## Request and captured context

```json
{
  "context": {
    "current_room": "3505",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3505"
  },
  "created_at": "2026-11-20T00:28:39Z",
  "description": "rocks lie to the east and seem like they block the exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c7dcc51346310a04ab74f6370ef03dd2",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -66.75
        ],
        "frame": "",
        "size": [
          1,
          1.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -67,
          1.27844774723053
        ]
      },
      "key": "mume:14464807",
      "map_id": "3505",
      "mmapper_cell": [
        248,
        -67,
        0
      ],
      "name": "Hidden Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:28:52.999Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): white rocks block an exit / do not read as one: the class is FIX.568; fixed with it.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Not solved. Asked to fable this. Fresh screenshot available.

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
