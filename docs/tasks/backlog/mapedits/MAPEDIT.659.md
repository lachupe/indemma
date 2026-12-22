---
id: "MAPEDIT.659"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "89a46ddc8cc350d4e4acc467641c9553"
requested_at: "2026-11-13T20:49:37Z"
closed: "2026-11-15"
---

# MAPEDIT.659 — ok, NO TREES HERE. I see at least 10

## Request and captured context

```json
{
  "context": {
    "current_room": "17755",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17755"
  },
  "created_at": "2026-11-13T20:49:37Z",
  "description": "ok, NO TREES HERE. I see at least 10",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "89a46ddc8cc350d4e4acc467641c9553",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -63.0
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
          233.0,
          -63.0,
          1.32897412776947
        ]
      },
      "key": "fp:7721dd41eb8a",
      "map_id": "17755",
      "mmapper_cell": [
        233,
        -63,
        0
      ],
      "name": "A Scorched Trail"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): no grass, flowers or trees grow on the four burnt rooms (vegetation 0 on 17752-17755, spec hand_20261114_lost_trail.json; 17755: "no trees or vegetation grow here"); the hedges drawn as green growth along the west sides of 17754 and 17755 are the plateau's slope now (sides_hand.json line mapedit660-lost-trail-plateau, see 660). Trees that stand on the hills round them (the Thicketed Hills, Cedar Brake) are not these rooms'. Undo: drop the vegetation fields and the side line. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> There are still some bushes to the west. Side. Likely proper way would be to raise the sides and remove asl vegeration. OR at least replace it with some rocks.

## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

No border at all on the west sides of A Scorched Trail 17755, The Lost Trail 17754 and A Lost Trail 17753, nor on the east sides of the plateau rooms across (High Plains 4325, Bleak Plains 4322, Rocky Outcropping 4321): `boundaries` none on both copies of each side, so no hedge of bushes (the field's default) and no boulders are drawn; the land itself rises to the plateau (sides_hand.json mapedit660-lost-trail-plateau and HS.667-671 kept; MAPEDIT.660: "No need to place boulders, make it terrain"). The user's first choice (raise the sides, no vegetation), not the rocks. Spec tools/place_by_hand/hand_20261114_lost_trail.json. Drawing only: no land, heights or water change. Undo: drop the boundaries fields of 17753-17755 and the 4321, 4322, 4325 lines and apply the spec again. Visual acceptance: pending (the package bake).
