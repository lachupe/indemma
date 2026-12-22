---
id: "MAPEDIT.256"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b79ddd592eb264d932591c2320f4128f"
requested_at: "2026-10-31T23:06:13Z"
closed: "2026-11-20"
---

# MAPEDIT.256 — this room has to be placed next to its parent room, that of one 1d. It has to be squeezed in as ston

## Request and captured context

```json
{
  "context": {
    "current_room": "110597",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110597"
  },
  "created_at": "2026-10-31T23:06:13Z",
  "description": "this room has to be placed next to its parent room, that of one 1d. It has to be squeezed in as stone pile or rock formation - whatever. Needs to be back where the exit is",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b79ddd592eb264d932591c2320f4128f",
  "rooms": [
    {
      "authored": {
        "centre": [
          60.0,
          -93.0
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
          60.0,
          -93.0,
          2.5
        ]
      },
      "key": "fp:28bdf205df8c",
      "map_id": "110597",
      "mmapper_cell": [
        60,
        -93,
        0
      ],
      "name": "Atop a Stone Pile"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): Atop a Stone Pile 110597 is squeezed into the south half of its parent Promontory above the Ruins 110552's cell (full width; 110552 keeps the north half, its east and west ways as before), and stands 2 over it: HS.620, an `at` of 6.85 against the promontory's baked 4.78 (it stood 9.0, 4.2 over it, all four sides cliffs); on the south half its sides to the promontory (2.07), Between the Ridges 110596 (1.6) and Jagged Plains 110551 (none) fall under the 2.4 a side may drop, so they are slopes; only the west side to the Ancient Ruins stays the promontory's own cliff. The way between them is a ladder (hand `ways`), standing where the two rooms touch. Left: the soft slopes and the ladder's place rest on the bake's numbers and on the ground-way piece, neither can be seen before a bake; read HS.620 against the new floor of 110552 after it. Specs: hand_20261101_harlond.json (rooms; apply with --force: its two `ways` fields count as removed by a hand) and heights_hand.json HS.620. Undo: put the earlier lines back (west/east halves), drop HS.620 and the two `ways`. Visual acceptance: pending.

## Batch 2026-11-01

Done: Atop a Stone Pile 110597 (was MMapper 60,-93, four cells off) now stands one storey up over its parent Promontory above the Ruins 110552 (59,-89,1), where the up exit is, 1x1. Spec hand_20261101_harlond.json. Picture: ~/mume/storage/mapedit-batch/2026-11-01/B/110597-play.png (a grassy rise with stones on the promontory). Undo: drop the line. Visual acceptance: pending.

Corrected by the batch lead: no storey for an outdoor height (standing rule), so 110597 is squeezed into the west half of 110552's cell on the ground storey, 110552 in the east half, and heights_hand HS.108 raises the stone pile 2 over the promontory (bake). geo: 110597 down -> 110552 beside, no jump.

Follow-up (the user, 2026-11-01: "a 2 m rise with soft slopes instead of cliffs, the ladder standing at the slope"): NOT changed, data alone cannot do it. The ring is not the pile's own rise: the bake (bake/planes_region.py side_kinds_step()) makes a face (letter C at 75 degrees and more) of every unwalked side whose drop is over step_max 2.4 (planes_faces.FACE_DROP), and the pile's west half-cell borders Ancient Ruins 110553 (floor 0.4) and the lower fields 110596/110463/110464 (4-5), 4 to 10 below the promontory (110552's own west and south sides are already C in heights.json). Only the walked side to 110552 is soft. The remaining hand knobs do not reach it: heights_hand statements have no cliff/soft field (HS.108's 2.0 is already under step_max), land_hand.json rock_edges `gentle` (45 degrees) applies to word-rock primitives only (planes_faces.ON_TOP reads "Top of a ...", not "Atop a Stone Pile") and names one side; sides_hand.json lines only restyle already closed sides. Options needing code or a new layout: let a `rock_edges`/side-fact entry make an unwalked field side gentle, or give the pile its own cell. Visual acceptance: pending.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the hand part holds, no edit: Atop a Stone Pile 110597 is squeezed into the south half of its parent Promontory above the Ruins 110552 (hand_20261101_harlond.json) and stands over it (heights_hand HS.620), with a ladder between them.
Left 2026-11-19: needs code: the soft slopes round the pile (the bake makes a face of every unwalked side that drops over 2.4; no hand knob reaches it). Visual acceptance: pending.
