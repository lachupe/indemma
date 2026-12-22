---
id: "MAPEDIT.609"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "edcaea36825d0b824d0d49056f539487"
requested_at: "2026-11-13T19:14:43Z"
closed: "2026-11-14"
---

# MAPEDIT.609 — to enable all other tickets, this, room 1e and room 2e should be squeezed into the southern rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "119654",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119654"
  },
  "created_at": "2026-11-13T19:14:43Z",
  "description": "to enable all other tickets, this, room 1e and room 2e should be squeezed into the southern rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "edcaea36825d0b824d0d49056f539487",
  "rooms": [
    {
      "authored": {
        "centre": [
          219.0,
          -12.0
        ],
        "frame": "space:the-corridor",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          219.0,
          -12.0,
          0.0
        ]
      },
      "key": "mume:13708690",
      "map_id": "119654",
      "mmapper_cell": [
        219,
        -12,
        0
      ],
      "name": "Arvedui's Memoir Chamber"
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

## Outcome 2026-11-14 (batch 1 Fornost, branch mapedit/batch1-fornost)

Fixed. The castle by the gate of Fornost is no miniature: the rules' keep miniature space:the-corridor (9 rooms at two thirds) is rejected in tools/place_by_hand/fornost_hand_20261114.json, and the two MMapper rows 219..221,-12 and -13 are squeezed into one row of cells (-12): Arvedui's Memoir Chamber 119654 over the Entrance Hall 116181 (219,-12, north and south halves), the Scout Trainer's Room 3928 ("room 1e") over The Corridor 3872 (220,-12), the City Planning Office 18861 ("room 2e") over The Corridor 3871 (221,-12); the Commandant's Office 3870 a full cell at 222,-12. This frees row -13 for the Staircase, the Soldiers Quarters, the Sleeping Room and 3866 (MAPEDIT.607/608/605) and 218,-12 for the Exercise Yard (604). `place_by_hand.py check`: every way inside the castle meets. Undo: drop the lines tagged fornost-hand-20261114 and the rejection of space:the-corridor (the spec). Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
