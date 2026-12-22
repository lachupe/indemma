---
id: "MAPEDIT.636"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "20cb29660f2b01d0b2ef4c7e1c6a35b4"
requested_at: "2026-11-13T20:07:18Z"
closed: "2026-11-30"
---

# MAPEDIT.636 — why is south sort of open and with a fence semi-blockingthe way?

## Request and captured context

```json
{
  "context": {
    "current_room": "117538",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117538"
  },
  "created_at": "2026-11-13T20:07:18Z",
  "description": "why is south sort of open and with a fence semi-blockingthe way?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "20cb29660f2b01d0b2ef4c7e1c6a35b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          205.0,
          -73.0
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
          205.0,
          -73.0,
          0.902895748615265
        ]
      },
      "key": "mume:6298429",
      "map_id": "117538",
      "mmapper_cell": [
        205,
        -73,
        0
      ],
      "name": "Grassy Field"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): looked at with FIX.496's census, not proven in its class. 117538 south (117533:north|117538:south): a dry-stone wall with a ditch stretch and a hedge join measures closed on the bake's own pieces in the release land of 2026-11-14, before the fix and after it (no gap of 0.9 units where nothing 1.0 tall stands, counting a wall's stacked courses). The FIX.496 rule (taller fillers, ruin heaps over 1.0) also applies here. Look again after the next release bake: if it still reads open, say what is seen there (a missing wall piece in the client, a stretch that reads low), and it gets its own ticket.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> South is still fully traverable. There is huge opening in the wall

## Triage 2026-11-30

Verdict b (duplicate or same topic): FIX.512's Linked line names MAPEDIT.636 (117538); the same doors/exits class (huge opening in the wall south). Superseded by FIX.512. Table: docs/tasks/triage-stale-1130.md.
