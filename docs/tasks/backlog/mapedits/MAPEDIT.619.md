---
id: "MAPEDIT.619"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bf80e1e77848b42209b013f91dc4890d"
requested_at: "2026-11-13T19:31:43Z"
stage: "shots"
branch: "feat/battlements-322"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.619 — we need battlement models or room handlers. There should be smallish walls and embrasures or this te

## Request and captured context

```json
{
  "context": {
    "current_room": "116945",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116945"
  },
  "created_at": "2026-11-13T19:31:43Z",
  "description": "we need battlement models or room handlers. There should be smallish walls and embrasures or this teeth",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bf80e1e77848b42209b013f91dc4890d",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -36.0
        ],
        "frame": "space:dark-entryway",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:dark-entryway",
        "position": [
          210.0,
          -36.0,
          1.0
        ]
      },
      "key": "mume:4959263",
      "map_id": "116945",
      "mmapper_cell": [
        210,
        -35,
        0
      ],
      "name": "Crumbling Battlement"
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

Triage 2026-11-14 (arch): Put back: needs a model (low eroded battlements with embrasures for the tower top), not hand data. Row `module:battlement-ruined-crenellated` added to docs/model-requests.md; a battlement room kind to place it would be code.

Worker me-1201d, 2026-12-01: still FEAT.322's (parked): 116945's four closed sides are open in the bake (closure none, outdoors), and the installed ruined merlon run is laid only on top of full numenorean_ruined walls; see MAPEDIT.1172's question (whether FEAT.322's bake step may be built now, with 5633/5634 as the trial).

Worker feat/battlements-322, 2026-12-01: FEAT.322's first slice (bake/battlements.py) closes 116945's four open sides with the low eroded ruined Dunedain battlement run (Numenorean_Battlement_Ruined raised to 1.3 m, merlons and embrasures), the room's name read as ruined; no hand edit. Unseen until the coordinator's bake; the floor's footing on the tower and the way down are not this slice's.
