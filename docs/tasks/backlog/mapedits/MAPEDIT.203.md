---
id: "MAPEDIT.203"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ec94b88909ac562219199f3316ba84f"
requested_at: "2026-10-31T12:32:13Z"
closed: "2026-11-15"
---

# MAPEDIT.203 — place the house in the southern room. I mean the instance, which has an entrance house drawn to the 

## Request and captured context

```json
{
  "context": {
    "current_room": "648",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "648"
  },
  "created_at": "2026-10-31T12:32:13Z",
  "description": "place the house in the southern room. I mean the instance, which has an entrance house drawn to the south east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ec94b88909ac562219199f3316ba84f",
  "rooms": [
    {
      "authored": {
        "centre": [
          46.0,
          -51.0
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
          46.0,
          -51.0,
          2.37092399597168
        ]
      },
      "key": "fp:84ccbcb0c9da",
      "map_id": "648",
      "mmapper_cell": [
        46,
        -51,
        0
      ],
      "name": "Pasture"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_west_lhun.json. The farmhouse's house drawn in the one cell south of Pasture 648 (its Portal at 46,-52). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: the house is exactly where it was): the space entry named no `front`, and a Portal is read under the space's front (SpaceSchema.front_said()), so the `at` 46,-52 and size 1x1 of its Portal were never read; the house kept its fitted footprint (2x1, 46.5,-52). Fixed in tools/place_by_hand/hand_20261031_west_lhun.json: the entry says `front` map:648 south. Visual acceptance: pending, the user's look.

Review round 2 (the user: "The house should be bigger ... it could take any form we like"): the house fills the two rooms' own footprint (Portal at 46.5,-52, size 2x1, no `stands`) with model Cozy_Cottage.glb.

Review round 2b: the Cozy_Cottage was fitted to 18 high and 16 deep over the pasture; space `model_height` 9 caps it (spec hand_20261031_west_lhun.json), so the house stands on the two cells of 649+650, opaque, farmhouse height; pictures round3/layout/648-play.png and 648-wide.png.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
