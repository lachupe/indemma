---
id: "MAPEDIT.690"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "817f90391f8d7df0bbdfe1a70c330e78"
requested_at: "2026-11-13T21:27:50Z"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "a10ebf993df5 2026-12-25"
landed_work: "a10ebf993df5"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "a10ebf993d", "verdict": "land", "check": ["test_word_cliffs.py"], "remaining": "bake; pictures 5245 and 5278 south, 5555 n, 118729 w, 120472 e", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "a10ebf993df5 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.690 — south here is NOT AN EXIT. looks very sloppy and easylly walkable

## Request and captured context

```json
{
  "context": {
    "current_room": "5245",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5245"
  },
  "created_at": "2026-11-13T21:27:50Z",
  "description": "south here is NOT AN EXIT. looks very sloppy and easylly walkable",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "817f90391f8d7df0bbdfe1a70c330e78",
  "rooms": [
    {
      "authored": {
        "centre": [
          288.0,
          -79.0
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
          288.0,
          -79.0,
          1.82744562625885
        ]
      },
      "key": "mume:7342156",
      "map_id": "5245",
      "mmapper_cell": [
        288,
        -79,
        0
      ],
      "name": "An Abandoned Path in the Broken Hills"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 5245 south (5245:south|5257:north), an escarpment body's side had a walkable gap of 5.52 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Still completelly open in this and eastern room

## Walls worker 2026-11-22 (fix/miniature-walls)

Cause: 5245:south|5257:north is a scree course; picture o690 shows separate cones with gaps up to 2.3 units between them (75% of the line closed by the bake's own measure, 53% at the crest). Fix on fix/miniature-walls (bake, waits for the landing bake): a scree heap closes over its crest only (bake/side_checks.py HEAP_CREST 0.6 of its base), so the closed-side check sees the gaps between the cones and fills them (more heaps and boulders) until no gap of 0.9 is left crest to crest; test tests/test_side_pieces.py test_a_scree_course_closes_crest_to_crest. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South of 5245 is still the knee-high row of pale pyramid scree with a clear walkable gap in the middle right; still looks sloppy and open.

Look at: 5245-side-south

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-play-south.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-play-east.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-side-south.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-side-east.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.690/5245-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

As MAPEDIT.624: scree is gone from ridge and escarpment sides. Offline on the ef78 land: 5245 south now crags (14 rocks, up to 4.6 tall), widest gap 0.05. Waits for the landing bake.

## Scree, reworked by the user's word (2026-11-22, fix/walls-2)

The user: "May we find out WHY it is walkable in this cases? And fit the problem here? ... make it higher and taller". The rock-instead-of-scree rule is reverted. Why these sides read walkable, measured on the ef78 land (all 443 scree courses on the land): every scree course stands about 1.2 tall (the median), whatever the land does; on 117226 north, 5806 east and 117141 west the land is flat across the side (mean step 0.3-0.8 over 8 units), on 118019 east and 5245 south a walkable 1.8-2.3, so the knee-high cones are the whole barrier, with gaps (3.2 at 5245, where the bake counted the gentle slope as closing). Rule (bake/side_scree.py): a scree course on a side whose land steps less than 4.0 across it closes its whole line by itself, its heaps 1.9 tall where the step is under 2.0 and graded down to the old height at 4.0; where the land steps more the scree is unchanged. Offline on the ef78 land: 5245 south heaps up to 1.75, widest gap 0.95 (one stretch the fillers could not stand on). Map-wide it changes 346 of 443 scree courses (273 to the full 1.9), 97 unchanged. Tests: tests/test_side_scree.py. Waits for the landing bake.

## Scree, by Fable's decision (2026-11-22, fix/walls-2; replaces the 1.9-height rule)

5245 south: the floors differ 3.2 on a gentle slope; for tonight a hand side line of rock (mapedit690-5245-south): 33 boulders up to 2.3 tall, widest gap 0.5. The land fix (a level step with a cut face) is FIX.615. Rule (bake/side_scree.py, side_compose fine_open, side_pieces fine_land branch): on a ridge's or escarpment's side the land does not close, scree stays only at the foot of a real rise (the land 2-6 units beyond stands 1.0 over the line and never falls 1.0); on level land the side lays the closure its words name (stone wall, hedge, fence: STAGE 1), on a drop or dip its course stands on the room's rim. STAGE 1 changes 89 of the 304 scree sides of the land (13 level with a named closure, 76 on a drop or dip); the 210 level sides with no closure words stay as they are, a sample of 12 pictured for the user (../storage/tmp/walls/level-sample on arch: 14336 east, 5319 north, 14723 south, 114002 north, 2031 south, 2123 north, 21158 west, 2504 north, 14441 south, 110500 east, 2098 east, 20839 north). Offline on the ef78 world; waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South is now a row of boulders, but waist-high with clear gaps in the middle through which the green field beyond shows; the eastern room is not pictured.

Look at: 5245-side-south (centre and centre-right gaps)

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-play-south.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-play-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-side-south.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-side-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.690/5245-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Needs verification 2026-12-11 (mapedit close pass)

Room 5245 An Abandoned Path in the Broken Hills, south side: a hand face line for '5245 south' (data/overlays/sides_hand.json, landed with FIX.615, 5c5d872761, 2026-12-04) replaced the scree row the verifier failed on 2026-11-22. Take a picture of 5245 looking south (and the east room).

## Question for the user

Landed and never pictured: is it right when you look at room 5245 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

## Audit 2026-12-20

Recorded verified ancestor `5c5d872761` (5245 south hand face line in `sides_hand.json`) and staged `shots` for picture verification.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: south of 5245 is still a ragged row of separate boulders about head high on the rim, with a clear gap in the middle through which the dome and trees beyond show (5245-side-south centre; 5245-close, 5245-play-south). The landed cliff face line (sides_hand mapedit690-5245-south, FIX.615) does not read as a cut face: no drop is seen, only the same boulder row the 2026-11-22 verifier failed. The room east of 5245 (the user's 'eastern room') is still not pictured

Look at: room 5245 at eye height facing south (centre gap), and the room east of 5245 at eye height facing south

Pictures:
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-play-south.png
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-play-east.png
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-side-south.png
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-side-east.png
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-overview.png
- <storage>/verify-queue/deepseek-1224/b28/MAPEDIT.690/5245-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: south of 5245 is a row of separate head-high boulders on flat ground with slits between them, no drop or cut face (5245-side-south). The eastern room the user named was not pictured: picture it with the fix.

## Note 2026-12-24

2026-12-24 re-fix on mapedit/refix-i-1224 @ a10ebf993d: cause, bake/planes/word_cliffs.py skipped the 5245 south cut ('a walk or water beyond', share 0.17), so only boulders lay on a ramp. Hand face lines now stand with walks kept (also lays 13 others once skipped: 5555 n, 6981 e, 11781 w, 15177 e, 112026 w, 112027 e, 112730 s, 113034 n+s, 113035 s, 118729 w, 120472 e, 120481 e). Added 5278 south (the eastern room) to the line. Unchecked: no bake, tests or pictures (machine held). Bake: steps 3 and 5 wake, and what reads them. Picture must show a cut rock face dropping south of 5245 and of 5278, walks on 5257/5274 intact.

## Independent review 2026-12-25 · a10ebf993d · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: a10ebf993d
- verdict: land
- check: test_word_cliffs.py
- remaining: bake; pictures 5245 and 5278 south, 5555 n, 118729 w, 120472 e
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
