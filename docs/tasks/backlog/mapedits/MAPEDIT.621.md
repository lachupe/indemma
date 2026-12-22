---
id: "MAPEDIT.621"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "592950caf238ea4c027f575a97368d14"
requested_at: "2026-11-13T19:35:10Z"
closed: "2026-11-28"
---

# MAPEDIT.621 — move this room like 0.5 rooms west and the western entrance together with it.

## Request and captured context

```json
{
  "context": {
    "current_room": "117114",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117114"
  },
  "created_at": "2026-11-13T19:35:10Z",
  "description": "move this room like 0.5 rooms west and the western entrance together with it.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "592950caf238ea4c027f575a97368d14",
  "rooms": [
    {
      "authored": {
        "centre": [
          223.0,
          -39.0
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
          223.0,
          -39.0,
          1.32430362701416
        ]
      },
      "key": "mume:16503319",
      "map_id": "117114",
      "mmapper_cell": [
        223,
        -39,
        0
      ],
      "name": "Edge of the Brush"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

Edge of the Brush 117114 half a cell west (middle 222.5,-39), so its way south to Dense Bushes 117113 meets as well as its way north; the Wolves' Den's mouth moved with it into the west half of the old cell (221.75,-39; half a cell wide), clear of 117192 west of it. Undo: drop the 117114 line and the space entry space:wolves-den from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> Moving the room resulted in transparent floor in this room.

## Diagnosis 2026-11-14 (instance-ground worker)

Off-screen captures on main: ~/mume/storage/instance-ground-2026-11-14/before/o-117114.png, o-117114-low.png, e-117114-n.png. From the side the room's ground is a see-through sheet at the character's feet (the bushes' stems show through it), the pool's dark water reaching the room's west edge. Not the instance-floor class (FIX.504); a world-ground class of its own, filed as FIX.507 (a land room moved off its authored cell onto the river's cells: plate given up by the authored cell's land_holds(), or the pool's water sheet over it). The edit itself stays; FIX.507 fixes the ground.

Capture rooms: 117114
