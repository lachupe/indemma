---
id: "MAPEDIT.1114"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "abe0b505067e129cded67086aef1703a"
requested_at: "2026-11-20T00:17:54Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1114 — a bit too many storys in that building east here

## Request and captured context

```json
{
  "context": {
    "current_room": "4682",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4682"
  },
  "created_at": "2026-11-20T00:17:54Z",
  "description": "a bit too many storys in that building east here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "abe0b505067e129cded67086aef1703a",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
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
          244,
          -71,
          1.59731662273407
        ]
      },
      "key": "mume:16672102",
      "map_id": "4682",
      "mmapper_cell": [
        244,
        -71,
        0
      ],
      "name": "Village Entrance"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:17:59.992Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Yeah, nothing changed. literaly. FABLE THIS PROBLEM. Somehow we cannot assign a single building without issues!
> And the building must be in THIS room, not the eastern one

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
