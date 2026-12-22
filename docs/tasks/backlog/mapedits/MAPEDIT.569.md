---
id: "MAPEDIT.569"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bbbe5f941cf3eb93fda8973f8d9f714d"
requested_at: "2026-11-02T22:44:24Z"
closed: "2026-11-15"
---

# MAPEDIT.569 — there should be no wall in the souther direction. There is an exit. room south should be literally s

## Request and captured context

```json
{
  "context": {
    "current_room": "61",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "61"
  },
  "created_at": "2026-11-02T22:44:24Z",
  "description": "there should be no wall in the souther direction. There is an exit. room south should be literally south and the exit S U should be south UP from it. two storeys, two levels. The room S U is on its own level but room east of it should gradually go back down to the normal level we ar eat in this room. SO, S U then one east is a bit lower, one more east is again lower and one more south is back to the \"ground\" level.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bbbe5f941cf3eb93fda8973f8d9f714d",
  "rooms": [
    {
      "authored": {
        "centre": [
          23.0,
          -41.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          23.0,
          -41.0,
          -1.0
        ]
      },
      "key": "fp:8f90214cd912",
      "map_id": "61",
      "mmapper_cell": [
        22,
        -38,
        0
      ],
      "name": "Gabil Felak"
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

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): Gabil Felak 61: tools/place_by_hand/hand_20261113_gabil_stair.json. Base of a Spiral Staircase 18059 (south of 61) moves from storey -2 to 61's own level (-1), directly south of it at (23,-42), so 61's south side is open (its south exit) and no storey-high wall stands there; Top of a Spiral Staircase 48 (S U) moves up to storey 0 over it, on its own level. Dum Khazdul 97311 (one east of 48) gets elevation 3.1 and 97310 (the next east) 1.5 over the ground level, so the way steps down 4.6 (the top) to 3.1 to 1.5 to 0 at 97309 (one more south, ground level). space_dump heights in the halls' frame: 48 0.0, 97311 -1.5, 97310 -3.1, 97309 -4.6, 18059 -4.6 (= 61's level), 0 stale, no new clash. Undo: drop the four room lines tagged hand-20261113-gabil-stair from layout_hand.json. Visual acceptance: pending (no preview bake or captures made; the lead batches the bake). The elevation steps are the Rat's-Nest way (room `elevation` in an instance's frame, since the bake gives instance rooms no height statements); whether the stair reads as one flight is for the look.
