---
id: "MAPEDIT.623"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3bbfddae0258f08e267b32f646783a39"
requested_at: "2026-11-13T19:36:29Z"
closed: "2026-11-14"
---

# MAPEDIT.623 — the tower should be a bit smaller and sit a bit more to the north, but still in this room

## Request and captured context

```json
{
  "context": {
    "current_room": "117141",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117141"
  },
  "created_at": "2026-11-13T19:36:29Z",
  "description": "the tower should be a bit smaller and sit a bit more to the north, but still in this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3bbfddae0258f08e267b32f646783a39",
  "rooms": [
    {
      "authored": {
        "centre": [
          219.0,
          -44.0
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
          219.0,
          -44.0,
          1.32048237323761
        ]
      },
      "key": "mume:8928178",
      "map_id": "117141",
      "mmapper_cell": [
        219,
        -44,
        0
      ],
      "name": "Black Tower on an Isolated Badland"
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

The black tower in Black Tower on an Isolated Badland 117141 is smaller (0.3125 of a cell a side, was 0.4375) and stands against the room's north side (219,-43.66), still inside the room. Undo: drop the space entry space:ground-floor-of-a-tower from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> still the same huge and too much to the south tower

## Acceptance redo 2026-11-14

The user: "still the same huge and too much to the south tower". Cause, found by reading the bake: the hand portal's `size` (0.3125) and `at` reach the layout (found.json shows them) but the tower is drawn by the bake's building front (bake/building_fronts.py, `buildings` row of 117141:north in mouth_seats.json: dark_tower, width 8.75, depth 8.75, inside, back 2.0), which reads only the edge's portal piece and takes the fixed `SIZES["dark_tower"]` (10 x 10, shrunk to 0.875). The edge's portal carries no hand size or `at`, so any hand size is ignored; the data change of batch 2 could never show. No hand-data lever exists (no new spec line written). Needs code: carry the hand portal's size (and `along`) from the layout into the building-front row (bake/building_fronts.py lay(), fronts_of()), then a bake; with a hand size of 5 units the tower's depth shrinks and its box sits against the north line. Status stays open (triage: bake code + bake, not hand data). Off-screen capture on arch was taken (view r623) but the Data collection dialog covered it; not conclusive alone.

## Fix 2026-11-14 (branch fix/fronts-hand-size)

The user's words stand: "still the same huge and too much to the south tower" (ask: "the tower should be a bit smaller and sit a bit more to the north, but still in this room").

Class fix: a hand's size and place of a way in now reach every drawn building front. SpaceEntries.hand_front() turns the hand's portal `at`/`size` (the front's, where the footprint is the hand's; a side way's `at`/`sized`) into `hand_front` {along, inside, width, depth}, carried on the edge's portal (EdgeWays._portal()); bake/building_fronts.py fronts_of() reads it and size_of()/along_of() win over the kind's SIZES and the side's middle; a middle inside the room stands the front inside. The land may still only shrink it (SHRINK), and the row keeps the hand's words (`hand`). A size is a model's only where both axes are under a cell; a cell or more is the old footprint and keeps the kind's size (decided by Fable, 2026-11-14). Count over the map (release bake of main bfa93ef0c): 23 of 120 drawn fronts carry a hand size or place, every one ignored by the bake (sized from SIZES at the side's middle); 6 of them visibly contradicted it (117141 N, 554 E, 648 S, 4668 S, 8896 N, 38005 S). After: the bake's census line `building fronts:` gives `hand` and `hand_ignored` (must be 0) once baked. Tests: tests/test_building_fronts.py (a hand size and place reach the drawn front; inside; land shrink kept; no front sized by SIZES past size_of()), tests/hand_front_smoke.gd.

117141: the existing hand values already say the ask (0.3125 cell = 5 units square, middle 5.4 units north of the room's middle, inside): the tower becomes 5 x 5 (was 8.75 x 8.75), inside the room, its back BACK_IN (2 units) short of the north side, its middle 4.5 units in from the line (was 6.4). No hand-data change. Needs a bake (edges + land stage) before it shows; visual acceptance pending.

## Acceptance 2026-11-14: done

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Could be still a little bit more to the north, but looks ok by now
