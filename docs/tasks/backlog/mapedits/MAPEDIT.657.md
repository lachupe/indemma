---
id: "MAPEDIT.657"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e0e0b1d6d610069ee4a4117aff7b9a7d"
requested_at: "2026-11-13T20:47:22Z"
closed: "2026-11-14"
---

# MAPEDIT.657 — mark this whole plae as landmark - this is a battlefield with LOTS OF BONES

## Request and captured context

```json
{
  "context": {
    "current_room": "17752",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17752"
  },
  "created_at": "2026-11-13T20:47:22Z",
  "description": "mark this whole plae as landmark - this is a battlefield with LOTS OF BONES",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e0e0b1d6d610069ee4a4117aff7b9a7d",
  "rooms": [
    {
      "authored": {
        "centre": [
          234.0,
          -65.0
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
          234.0,
          -65.0,
          1.24617862701416
        ]
      },
      "key": "fp:3dc11d71a4f1",
      "map_id": "17752",
      "mmapper_cell": [
        234,
        -65,
        0
      ],
      "name": "A Lost Trail"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): the Lost Trail battlefield (17752-17755) is a landmark: registry entry LM.lost-trail "The Lost Trail" (data/overlays/landmarks_hand.json, tier 3, kind region, label at 17754; draft like every entry). Decided by Fable, 2026-11-14: kind region (the registry has no battlefield kind; adding one is code). Its four rooms carry many bones, bone heaps, lying skeletons and orkish armour (see 658). Undo: drop LM.lost-trail. Visual acceptance: pending.
