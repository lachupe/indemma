---
id: "MAPEDIT.677"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2bbe78d2a55b24eb515e61b2230359ab"
requested_at: "2026-11-13T21:09:12Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 df6cd648d5d00be8 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.677 — east is not an exit

## Request and captured context

```json
{
  "context": {
    "current_room": "118019",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118019"
  },
  "created_at": "2026-11-13T21:09:12Z",
  "description": "east is not an exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2bbe78d2a55b24eb515e61b2230359ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.0,
          -82.0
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
          220.0,
          -82.0,
          3.3619225025177
        ]
      },
      "key": "mume:1254199",
      "map_id": "118019",
      "mmapper_cell": [
        220,
        -82,
        0
      ],
      "name": "Grassy Peak of a Down"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 118019 east (118016:west|118019:east), a ridge body's side had a walkable gap of 3.39 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Still open

## Walls worker 2026-11-22 (fix/miniature-walls)

Cause: 118016:west|118019:east is a scree course (cones 1.15-1.4 tall, counted closed by their full base); picture o677 reads as a walkable slope with loose rocks. Fix on fix/miniature-walls (bake, waits for the landing bake): a scree heap closes over its crest only (bake/side_checks.py HEAP_CREST 0.6 of its base), so the closed-side check sees the gaps between the cones and fills them (more heaps and boulders) until no gap of 0.9 is left crest to crest; test tests/test_side_pieces.py test_a_scree_course_closes_crest_to_crest. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Scree, reworked by the user's word (2026-11-22, fix/walls-2)

The user: "May we find out WHY it is walkable in this cases? And fit the problem here? ... make it higher and taller". The rock-instead-of-scree rule is reverted. Why these sides read walkable, measured on the ef78 land (all 443 scree courses on the land): every scree course stands about 1.2 tall (the median), whatever the land does; on 117226 north, 5806 east and 117141 west the land is flat across the side (mean step 0.3-0.8 over 8 units), on 118019 east and 5245 south a walkable 1.8-2.3, so the knee-high cones are the whole barrier, with gaps (3.2 at 5245, where the bake counted the gentle slope as closing). Rule (bake/side_scree.py): a scree course on a side whose land steps less than 4.0 across it closes its whole line by itself, its heaps 1.9 tall where the step is under 2.0 and graded down to the old height at 4.0; where the land steps more the scree is unchanged. Offline on the ef78 land: 118019 east heaps 1.9, widest gap 0.28. Map-wide it changes 346 of 443 scree courses (273 to the full 1.9), 97 unchanged. Tests: tests/test_side_scree.py. Waits for the landing bake.

## Scree, by Fable's decision (2026-11-22, fix/walls-2; replaces the 1.9-height rule)

118019 east: a dip, so its scree course stands on the room's rim (widest gap 0.55, heaps up to 1.74). Rule (bake/side_scree.py, side_compose fine_open, side_pieces fine_land branch): on a ridge's or escarpment's side the land does not close, scree stays only at the foot of a real rise (the land 2-6 units beyond stands 1.0 over the line and never falls 1.0); on level land the side lays the closure its words name (stone wall, hedge, fence: STAGE 1), on a drop or dip its course stands on the room's rim. STAGE 1 changes 89 of the 304 scree sides of the land (13 level with a named closure, 76 on a drop or dip); the 210 level sides with no closure words stay as they are, a sample of 12 pictured for the user (../storage/tmp/walls/level-sample on arch: 14336 east, 5319 north, 14723 south, 114002 north, 2031 south, 2123 north, 21158 west, 2504 north, 14441 south, 110500 east, 2098 east, 20839 north). Offline on the ef78 world; waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East is still open: a gentle grassy slope with a few separate rock spires, open ground between them; a white plaster-like patch lies on the slope west of the room.

Look at: 118019-side-east, 118019-play-east

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.677/118019-play-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.677/118019-side-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.677/118019-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.677/118019-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
