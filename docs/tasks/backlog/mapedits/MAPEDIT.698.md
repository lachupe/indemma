---
id: "MAPEDIT.698"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7716c93a30fdfb27f1b0db2fa87986da"
requested_at: "2026-11-13T21:37:41Z"
closed: "2026-11-14"
---

# MAPEDIT.698 — also, no exits N E W S. An idea for the instance, place all rooms as a stair, next to each other, i.

## Request and captured context

```json
{
  "context": {
    "current_room": "5425",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5425"
  },
  "created_at": "2026-11-13T21:37:41Z",
  "description": "also, no exits N E W S. An idea for the instance, place all rooms as a stair, next to each other, i.e. U E, U E, U E from each other",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7716c93a30fdfb27f1b0db2fa87986da",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -81.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "",
        "position": [
          296.0,
          -83.0,
          0.223760187625885
        ]
      },
      "key": "mume:1392327",
      "map_id": "5425",
      "mmapper_cell": [
        296,
        -87,
        0
      ],
      "name": "A Stone Staircase"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

The stair as the user drew it, U E, U E, U E: in the cave's instance, on its level, side by side going west from Cave in
the Hillside 5400 (296,-81): A Stone Staircase 5424 at (295,-81) 3 units under 5400, 5425 at (294,-81) 6 under, 5426
at (293,-81) 9 under (hand `elevation`, the most a hand gives is two storeys, 9.2), each flight's way up drawn as
stairs along its flank (hand `climb`, kind stairs, rise 3); 5400 stays on the cave's level (elevation 0). So each room
is up and east of the one below it; 5426's hidden west way leads on west into the stoor village (699), its slab inside
5426 against the west side. `place_by_hand.py check` lists the six up/down ways as "do not meet" (it knows only ways
straight over or under); the exit lines draw no arrow for a way up or down to a room beside on the same level
(ExitLines.jump(), STEP_REACH). "no exits N E W S" (open sides): FIX.496. Unbaked: the stair's look is proved by the
package bake.
Undo: drop the four lines of 5400, 5424-5426 in the spec. Visual acceptance: pending.
