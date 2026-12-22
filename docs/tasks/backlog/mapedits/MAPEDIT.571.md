---
id: "MAPEDIT.571"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1b27f1c8a920eab7c476cbbd0e84b763"
requested_at: "2026-11-13T15:44:14Z"
closed: "2026-11-14"
---

# MAPEDIT.571 — make this room an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "119686",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119686"
  },
  "created_at": "2026-11-13T15:44:14Z",
  "description": "make this room an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1b27f1c8a920eab7c476cbbd0e84b763",
  "rooms": [
    {
      "authored": {
        "centre": [
          278.0,
          -170.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          278.0,
          -170.0,
          -1.48108696937561
        ]
      },
      "key": "mume:590292",
      "map_id": "119686",
      "mmapper_cell": [
        276,
        -169,
        -1
      ],
      "name": "A Dark Plunge"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

119686 A Dark Plunge, request 1b27f1c8 (15:44): make this room an instance. Map edit, after the bugfixes (FIX.480-FIX.485).

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): A Dark Plunge (119686) is an instance of its own (space:a-dark-plunge, display instance, icon cave), entered from the Debris Pile 95761 by its north way (its south way and the pool 12189's south way lead to it too; 12379 south is its way out), tools/place_by_hand/hand_20261113_dark_plunge.json. The room's world position line of MAPEDIT.447 (under the causeway, spec hand-20261107-greyflood) is removed from the layer and from that spec, since a room of a space stands in its own frame. space_dump: the room's space is space:a-dark-plunge, portal at (278,-169.72) on the Debris Pile's north side, 0 stale. Undo: drop the `space:a-dark-plunge` line, and put the 119686 position line of hand_20261107_greyflood.json back (git history of that spec). Visual acceptance: pending (no preview bake or captures made; the lead batches the bake).
