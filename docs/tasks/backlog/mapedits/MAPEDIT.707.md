---
id: "MAPEDIT.707"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b9629eecc65f6e39e9fd7020437b45c7"
requested_at: "2026-11-13T21:49:02Z"
closed: "2026-11-30"
---

# MAPEDIT.707 — there got to be a GATE to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "5579",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5579"
  },
  "created_at": "2026-11-13T21:49:02Z",
  "description": "there got to be a GATE to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b9629eecc65f6e39e9fd7020437b45c7",
  "rooms": [
    {
      "authored": {
        "centre": [
          319.0,
          -67.0
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          319.0,
          -67.0,
          0.0
        ]
      },
      "key": "mume:13312565",
      "map_id": "5579",
      "mmapper_cell": [
        319,
        -67,
        0
      ],
      "name": "Ruined Gatehouse"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Fixed in data/overlays/instances_hand.json (space:the-last-bridge-fortress, fort site): the gate on 5567 east is a rusty iron portcullis (leaf grate, from "to the west a very rusty portcullis still stands" in 5579, was a wooden leaf) and the gatehouse's inner way east to the courtyard is a leafless stone gateway ("only the bronze hinges remain"). Undo: set the leaf back to wood and drop the 5579 inner entrance. Needs the next bake to show; visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> NOT SOLVED! This is a general and overall issue. Shitload of doors are affected by this. RESEARCH! ALL CASES!

## Triage 2026-11-30

Verdict b (duplicate or same topic): FIX.512's Linked line names MAPEDIT.707 (5579) and its reported case a_read_hidden (portcullis shown as slab); the user's acceptance 2026-11-14 asked for research of all cases, which is FIX.512. Superseded by FIX.512. Table: docs/tasks/triage-stale-1130.md.
