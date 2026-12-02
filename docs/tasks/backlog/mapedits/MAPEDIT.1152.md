---
id: "MAPEDIT.1152"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a32f5afb78dc10a483eb51e7e1c6d249"
requested_at: "2026-11-20T22:50:00Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1152 — why is this a hill?

## Request and captured context

```json
{
  "context": {
    "current_room": "17535",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17535"
  },
  "created_at": "2026-11-20T22:50:00Z",
  "description": "why is this a hill?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a32f5afb78dc10a483eb51e7e1c6d249",
  "rooms": [
    {
      "authored": {
        "centre": [
          41,
          -39
        ],
        "frame": "space:dense-forest",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          37,
          -46,
          8.77717399597168
        ]
      },
      "key": "local:9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83:17535",
      "map_id": "17535",
      "mmapper_cell": [
        41,
        -39,
        0
      ],
      "name": "Dense Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a89befff",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T22:50:06.104Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: C. Land that should not be there (route: with MAPEDIT.1149, the hill at the guard tower)
Note: a forest room reads as a hill, two cells from the tower

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Broken, added new ticket with a screenshot

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
