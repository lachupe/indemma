---
id: "MAPEDIT.576"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "900213b5a448bb0da4c23b672462db0c"
requested_at: "2026-11-13T16:14:12Z"
closed: "2026-11-14"
---

# MAPEDIT.576 — this is an instance, including rooms n u etc

## Request and captured context

```json
{
  "context": {
    "current_room": "105039",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105039"
  },
  "created_at": "2026-11-13T16:14:12Z",
  "description": "this is an instance, including rooms n u etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "900213b5a448bb0da4c23b672462db0c",
  "rooms": [
    {
      "authored": {
        "centre": [
          334.0,
          -184.0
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
          334.0,
          -184.0,
          2.73097825050354
        ]
      },
      "key": "fp:9261f53b60c2",
      "map_id": "105039",
      "mmapper_cell": [
        334,
        -184,
        0
      ],
      "name": "Caved-in Corridor"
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

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): The cellar under the ruined halfling village is an instance (space:old-pantry): the Old Pantry (13463) and the Caved-in Corridor (105039), entered by the way down from Ancient Settlement 13453 (a stairwell portal beside it, in the world at (330.93,-184.89)), tools/place_by_hand/hand_20261113_old_pantry.json. space_dump: both rooms now in the space (they stood in the world at (334,-183) and (334,-184), three cells east of their entrance), 0 stale. Undo: drop the `space:old-pantry` line from layout_hand.json. Visual acceptance: pending (no preview bake or captures made; the lead batches the bake).

## Open questions

- "including rooms n u etc": I took n (13463 Old Pantry) and left out u of it, Ancient Settlement 13453, because it is the village's street room (terrain CITY, with the way down to the cellar) and an instance cannot hold a street room that is also where the world's village stands. If the user meant 13453 (and the rooms round it) in the instance too, say so: it is a bigger edit (the village).
