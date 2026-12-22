---
id: "MAPEDIT.572"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "55e21a423ab8f59cc5578c0722154697"
requested_at: "2026-11-13T16:09:11Z"
closed: "2026-12-12"
---

# MAPEDIT.572 — make this place an isntance AND move this and southern rooms 1s, where they belong

## Request and captured context

```json
{
  "context": {
    "current_room": "12856",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12856"
  },
  "created_at": "2026-11-13T16:09:11Z",
  "description": "make this place an isntance AND move this and southern rooms 1s, where they belong",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "55e21a423ab8f59cc5578c0722154697",
  "rooms": [
    {
      "authored": {
        "centre": [
          308.0,
          -191.0
        ],
        "frame": "space:a-small-corral",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-small-encampment",
        "position": [
          308.0,
          -190.0,
          0.0
        ]
      },
      "key": "mume:4643519",
      "map_id": "12856",
      "mmapper_cell": [
        308,
        -191,
        0
      ],
      "name": "A Small Corral"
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

Package with FIX.484 (12864 Near an Encampment, Dunlending encampment); siblings MAPEDIT.573, MAPEDIT.574.

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): A Small Corral (12856) and the Chicken Coop (12857) are now an instance of their own (space:a-small-corral, display instance, model Dunland_Cattle_Byre.glb instead of the rules' stone house), tools/place_by_hand/hand_20261113_dunland_camp.json. The rooms stand on their own MMapper cells in the instance's frame, (308,-191) and (308,-192), one cell south of where the miniature drew them ((308,-190), (308,-191)), and the way in stands on the cell west of A Small Encampment 12855 (portal at (308,-191), one whole cell). space_dump before/after: the two rooms' centres moved exactly (0,-1); nothing else moved. Undo: drop the `space:a-small-corral` line from data/overlays/layout_hand.json (or the spec's space, then apply again). Visual acceptance: pending (no preview bake or captures made; the lead batches the bake).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> 12855 and 12856 must be one instance. The doors and entrances in this zone should be reviewed.

## Round 2 2026-11-15 (worker me1115a, branch mapedit/me1115a)

The user: "12855 and 12856 must be one instance. The doors and entrances in this zone should be reviewed." Fix (data): the corral's own instance (round 1, display instance with the cattle byre model) is rejected (`space:a-small-corral` state rejected, tools/place_by_hand/hand_20261113_dunland_camp.json), so the corral 12856 and the coop 12857 are rooms of the camp's one instance (space:a-small-encampment, which claimed all six rooms already): rooms on their MMapper cells (308,-191), (308,-192) beside 12855 (309,-191); the camp's instance now holds four rooms in a 2 x 3 box (scale 1/3, was 1/2). The cattle byre model is no longer used (the spec's git history has the old entry). Undo: drop the rejected corral line and the spec's corral space returns. NOT done: the review of doors and entrances in this zone waits for m1115j (doors are another worker's).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/me1115a@5d6522a92
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Picture check 2026-12-11

Room 12856, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.572/12856-play-south.png (one orbit view, laptop).

Verdict: retake. Corral stands isolated like an instance, but whether it and the southern rooms sit where they belong needs a wider view of the village.

Missing view: Corral stands isolated like an instance, but whether it and the southern rooms sit where they belong needs a wider view of the village.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Corral stands isolated like an instance, but whether it and the southern rooms sit where they belong needs a wider view of the village.)
