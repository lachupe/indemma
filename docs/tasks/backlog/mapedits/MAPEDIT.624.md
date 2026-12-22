---
id: "MAPEDIT.624"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f8192a94b123a79c103a78bd5b62ab08"
requested_at: "2026-11-13T19:37:05Z"
closed: "2026-11-27"
---

# MAPEDIT.624 — north is fully open, though there is no exit at all

## Request and captured context

```json
{
  "context": {
    "current_room": "117226",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117226"
  },
  "created_at": "2026-11-13T19:37:05Z",
  "description": "north is fully open, though there is no exit at all",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f8192a94b123a79c103a78bd5b62ab08",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.0,
          -45.0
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
          215.0,
          -45.0,
          1.13960599899292
        ]
      },
      "key": "fp:5a36fadaf721",
      "map_id": "117226",
      "mmapper_cell": [
        215,
        -45,
        0
      ],
      "name": "Abandoned Farmland"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 117226 north (117221:south|117226:north), a ridge body's side had a walkable gap of 3.89 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> north is still traversible

## Fix 2026-11-14 (FIX.496b)

117226 north (117221:south|117226:north): the ridge stands back here (the ground rises only 0.9 over the band), so the side is a fine course of scree; its 1.0-1.5 boulders stood staggered across a 3-unit band, the shadow closed, and 1.2 units of grass lay between two of them (0.97 on the new census). Now the closing pieces make one barrier along the side.

Cause (both): FIX.496's census measured a side's closing pieces by their shadow on the side's line and counted every piece of 1.0 or more,
whatever it was. Reeds (a stand-in of 9-14 thin stalks), tufts and tree trunks counted as closing although the eye goes through them, and
pieces staggered across the band (a boulder two units in front of the next) closed the shadow while open grass ran between them. Fix (bake/side_sparse.py,
bake/side_census.py; the look rule decided by Fable, 2026-11-14): see-through growth never closes a side; a sparse course (reed_bed,
marsh_pool, tussock) is closed by low wet-brush scrub (marsh_scrub, 1.15-1.5) with its reeds thinned to dressing in front of and behind it;
a sparse stretch on a side whose main kind closes is that main kind with the reeds at its foot ("Just use the wall"); fillers are always
a closing kind; and a side counts as closed only where its closing pieces make one barrier end to end (no 0.9 of open ground between two
footprints; deep water and an exit's way end a barrier), T0 filling the course line or bridging the break where it does not. Count
(the census over the side pieces pass on main bfa93ef0c's release land, the same new measure both ways): closed sides with no exit
drawn walkable 1447 before, 0 after (T0, T1 failures 0); the old shadow measure said 0 before. Captures before (off screen, main
bfa93ef0c): arch storage/fix496b/before/ (117122-*, 117226-*; a "Data collection program" dialog covers the middle of each). Branch
fix/496-sides-really-closed. WAITS FOR THE NEXT RELEASE BAKE (side pieces).

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Still the same stupid white rocks issue

## Walls worker 2026-11-22 (fix/miniature-walls)

Cause: the ridge side 117221:south|117226:north is a course of scree cones (pieces 1.1-1.45 tall) that the bake counted closed by each heap's full base; on the picture o624 the pale low heaps stand apart and read walkable. Fix on fix/miniature-walls (bake, waits for the landing bake): a scree heap closes over its crest only (bake/side_checks.py HEAP_CREST 0.6 of its base), so the closed-side check sees the gaps between the cones and fills them (more heaps and boulders) until no gap of 0.9 is left crest to crest; test tests/test_side_pieces.py test_a_scree_course_closes_crest_to_crest. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North of 117226 is still the same row of pale pyramid scree rocks the user called the white rocks issue, knee-high, with a dark wall stub at its west end.

Look at: 117226-side-north, 117226-close

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.624/117226-play-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.624/117226-side-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.624/117226-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.624/117226-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The crest rule ran (the baked course measures closed at the crest, widest 0.8) but the side stays a row of pale knee-high scree cones: scree itself reads walkable. Fix: a ridge's or escarpment's own course is rock (crag, boulder field), never scree (bake/side_compose.py FOOT_KINDS). Offline on the ef78 land: 117226 north now 17 boulders up to 2.4 tall, widest gap 0.44. Waits for the landing bake.

## Scree, reworked by the user's word (2026-11-22, fix/walls-2)

The user: "May we find out WHY it is walkable in this cases? And fit the problem here? ... make it higher and taller". The rock-instead-of-scree rule is reverted. Why these sides read walkable, measured on the ef78 land (all 443 scree courses on the land): every scree course stands about 1.2 tall (the median), whatever the land does; on 117226 north, 5806 east and 117141 west the land is flat across the side (mean step 0.3-0.8 over 8 units), on 118019 east and 5245 south a walkable 1.8-2.3, so the knee-high cones are the whole barrier, with gaps (3.2 at 5245, where the bake counted the gentle slope as closing). Rule (bake/side_scree.py): a scree course on a side whose land steps less than 4.0 across it closes its whole line by itself, its heaps 1.9 tall where the step is under 2.0 and graded down to the old height at 4.0; where the land steps more the scree is unchanged. Offline on the ef78 land: 117226 north heaps 1.9, widest gap 0.21. Map-wide it changes 346 of 443 scree courses (273 to the full 1.9), 97 unchanged. Tests: tests/test_side_scree.py. Waits for the landing bake.

## Scree, by Fable's decision (2026-11-22, fix/walls-2; replaces the 1.9-height rule)

117226 north: level, its words name a stone wall, so a dry-stone wall from end to end (80 courses, widest gap 0). Rule (bake/side_scree.py, side_compose fine_open, side_pieces fine_land branch): on a ridge's or escarpment's side the land does not close, scree stays only at the foot of a real rise (the land 2-6 units beyond stands 1.0 over the line and never falls 1.0); on level land the side lays the closure its words name (stone wall, hedge, fence: STAGE 1), on a drop or dip its course stands on the room's rim. STAGE 1 changes 89 of the 304 scree sides of the land (13 level with a named closure, 76 on a drop or dip); the 210 level sides with no closure words stay as they are, a sample of 12 pictured for the user (../storage/tmp/walls/level-sample on arch: 14336 east, 5319 north, 14723 south, 114002 north, 2031 south, 2123 north, 21158 west, 2504 north, 14441 south, 110500 east, 2098 east, 20839 north). Offline on the ef78 world; waits for the landing bake.
