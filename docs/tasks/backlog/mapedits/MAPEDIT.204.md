---
id: "MAPEDIT.204"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ae0613f1063f9d3225f0cac6383b9365"
requested_at: "2026-10-31T12:33:14Z"
closed: "2026-12-16"
---

# MAPEDIT.204 — we need proper "levee" type of exit to the west, which then leads to the entrance. We need this conc

## Request and captured context

```json
{
  "context": {
    "current_room": "195",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "195"
  },
  "created_at": "2026-10-31T12:33:14Z",
  "description": "we need proper \"levee\" type of exit to the west, which then leads to the entrance. We need this concept exit is the visual portal to the instance better developed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ae0613f1063f9d3225f0cac6383b9365",
  "rooms": [
    {
      "authored": {
        "centre": [
          56.0,
          -43.0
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
          56.0,
          -43.0,
          1.11115825176239
        ]
      },
      "key": "mume:11805302",
      "map_id": "195",
      "mmapper_cell": [
        56,
        -43,
        0
      ],
      "name": "Bend in the Worn Trail"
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

## Batch 2026-10-31

The levee way is FEAT.171.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.171.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: waits on FEAT.171 (the levee way to an instance's entrance); no hand change can draw it before that feature.

## Model plan (2026-12-11)

- Thing: `none (an exit design: FEAT.171, the levee way to an instance entrance)`
- Classification: NOT-A-MODEL
- Place: map room 195 Bend in the Worn Trail (the Lhun Valley), the west exit to the entrance of an instance
- Culture: neutral (Lhun valley floodplain)
- Tone: natural, muddy, river-cut
- Existing models checked: ticket body: the levee way is FEAT.171; no model named
- Verdict: NOT-A-MODEL: a rule/design question (how a way into an instance looks from open land), FEAT.171. For the coordinator: needs-decision, stays open there.
- Not a model request: no row; the ticket stays as it is.

## Decision 2026-12-11 (mapedit-decide-1211)

Closed without a question (2026-12-11): the batch note of 2026-10-31 already says the levee way is FEAT.171 (a raised bank or causeway carrying an exit to an instance entrance); this request is that concept.
