---
id: "FEAT.733"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "mume-4e"
verification: {"visual": "Four views after the bake: the house in the open valley, the bridge on both banks, no pit; tests/test_laid_ground.py green on the baked land"}
topic_plan: "self"
fast_check: "tests/test_laid_ground.py"
deep_check: "tests/test_rivendell_river.py on the baked land"
implementers: ["e4b69b55-4dc7-5f60-b18e-8d2b4be949ba", "mume-4e"]
stage: "handed-over"
branch: "feat/733-open-valley-1230@ccb6fac0e2"
worktree: "mume3d-rv-open-valley-1230"
stage_note: "waits for the next planned bake"
assignment: {"session": "e4b69b55-4dc7-5f60-b18e-8d2b4be949ba", "name": "mume-4e", "machine": "archalpha", "worktree": "mume3d-rv-open-valley-1230", "branch": "feat/733-open-valley-1230@ccb6fac0e2", "started": "2026-12-30T21:53:14Z"}
---

# FEAT.733 — Rivendell's valley: the miniature stands in an open green valley, not in a slot between two cliffs (first and most critical part of Rivendell)
## Goal and scope

Request (the user): 2026-12-25 "We wanted to improve the way the valley looks. Right now its one full cliff sides drop. It should be something softer. [...] Then the valley should be a bit widers, so that we can place noticable houses and the bridge etc. It has to somehow work with a room of almost full side dropping water, then our miniature with the river flowing, then rapids afterwards."; the same day "I'd prefer to extend north and south at the same time and at best 1/3 of the room size"; 2026-12-30 "The valley still does not fit what we have. Rivendell needs some reshaped valley, esp. connection for the bridge on the other side."; of the trials' pictures "Much better, but keep improving. The river should be may be smaller and closer height wise" and "Looks much better, keep working!".
Outcome: Rivendell's miniature stands in an open green valley on the open map, its bridge ends on ground on both banks, the river is narrower and nearer the ground's height; the falls and the gorge upstream (7064, 7135) stay. No room moves a cell. Excluded: the miniature's own look from close by, the instances inside Rivendell (FIX.2431).
Constraints: BAKE IS EXPENSIVE (AGENTS.md): goes with the next planned bake, never one of its own; docs/contracts/bake-rules.md.

Fact and owner: land.laid_ground (new), bake/planes/laid_ground.py:laid_step.

## Acceptance

- The baked land and water round the house are the hand patch GP.1 at every held point (tests/test_laid_ground.py ShippedLand, skipped until the bake).
- Both ends of the bridge stand on dry ground (tests/test_rivendell_river.py).
- Whoever walks the river through 7135, 6969, 6945 and 6944 stands in water (tests/test_laid_ground.py).
- The miniature's cell is not sunk: no grey pit under or beside the house (picture after the bake).
- Outside the valley only the owner of Fornost's old castle's cell (217,-28) changes; its look stays (trial pictures before and after are the same).
- The user looks at the valley in the game after the bake.

## Validation

Tests: test_laid_ground, test_rivendell_river, test_rivendell_small, test_bake_spaces, test_side_way, test_land_features, test_land_reading_first, test_planes_tiles.
Capture rooms: 7487, 6969
After the bake: the four views of storage/topics/rv-valley-1230/valley.views, and a look at the patch's north-west corner, where the trial had steps up to 4.6 that a real solve should ease.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-22

2026-12-22, study (storage/topics/feat-633/review-43/claude-1221/design-rivendell-valley.md, read only, not yet checked by a second reader). CAUSE: the depth round of 2026-12-01, 182 height rows, after the user's words of 2026-11-30 'The waterfall and rapids do no seem that big and deadly' and the choice 'Both, raise the rims and sink the Bruinen': rims +8 (119699 22 to 30, 7487 21 to 29), river down; every drop over 2.4 within a cell then becomes a cut face of 78 to 84 degrees. PROPOSAL B: the ring of moor cells round the house becomes green terraces (119699 22.5, 7487 20, outer rim 24 to 26.5), shelf 14 and river 8.5 stay, the falls and their rocky pinch at 7058/7136/7135 stay with their full drop, 30 to 45 rows, hand slope lines instead of word cliffs on the house's side, bridge with both ends on ground, planting. ASKED THE USER 16:25: may the rims round the house go down again while the falls keep their height; and one small trial bake with one picture.

## Note 2026-12-22

2026-12-22 16:30, the user on the cause: 'After that we dramatically dropped the valley.' Checked in heights_hand.json: on 2026-12-01 the rims rose by 8 (119699 22 to 30, 7058 22.5 to 30.5) AND the river fell by 3.8 (6969 9.8 to 6.0, 8.5 since 12-21): spur to river 12.7, then 24.5, now 22. Read as: the rims round the house go back down, the sunk river keeps the falls high. Next: second read and the exact rows on paper, then one small trial bake with one before and after picture for the user, after bake1300 and the second package; nothing lands before the user's look.

## Note 2026-12-22

2026-12-22 16:35, the user: may the rims round the house go down again while the falls stay high? 'I guess so, if needed - assign deepseek to read the rooms around, align with the terrain readings etc'. Reading of 238 rooms with their land readings: valley-rooms-reading.md (runner).

## Note 2026-12-22

2026-12-22 16:55: first trial joined from three readings: 19 height rows (119699 30 to 22, 7058 30.5 to 26, 7487 29 to 21, 7492 27 to 19, 7494 28 to 24 ...), every walked exit within the limits, no water or falls touched. indemma-knowledge readings/rivendell-2026-12-22/valley-trial.md. Order: bake1300 lands, second package handed over, then the preview (18 to 20 minutes) and a before and after picture for the user.

## Note 2026-12-22

2026-12-22: the shapers read the older side readings (sd-2) and rr-6 rises, not readings_land.json.gz's sides (review-land-readings-733.md): corrections go there, second round running, before the valley's trial.

## Note 2026-12-25: a softer, wider valley

2026-12-25, the user: "We wanted to improve the way the valley looks. Right now its one full cliff sides drop. It should be something softer. I guess the highmoors as well as rivendell as soft of on a plateu. So the drop from high moors to the valley shouldn't be as dramatic as now. Then the valley should be a bit widers, so that we can place noticable houses and the bridge etc. It has to somehow work with a room of almost full side dropping water, then our miniature with the river flowing, then rapids afterwards." This replaces the raised rims of 2026-11-30; the falls stay high. Plan: storage/topics/feat-633/review-43/claude-1221/valley-plan-1225.md. Asked: move the southern moor one cell south, or slopes only.

## Decision 2026-12-25: a third of a room on each side

2026-12-25, the user's decision: "One square is one full room size? I'd prefer to extend north and south at the same time and at best 1/3 of the room size". Read as: 119699 (north) and 7487 (south) give up about a third of their depth to the valley, no room moves a cell; the valley at the miniature goes from 16 to about 27 units.

## State 2026-12-30: the bridge and the south bank

The user, 2026-12-30: "Rivendell most importantly. ... The valley still does not fit what we have. Rivendell needs some reshaped valley, esp. connection for the bridge on the other side. The actual miniature itself is probably OK, though looks like childs toy from close." MAPEDIT.1617, .1618 and .1619 were closed by the word "Close all landed tickets", not by a look; this request keeps their subject open here. Measured on the bake of d59c69df41 (files only, no Godot), z south of the middle of cell (386,-76), at the bridge x=-2: shelf 14.0 to z=-3; river bed 9.5 from z=-1 to z=7 (level 10.0); bank 12.2 at z=8, 14.7 at z=9, then 16.4 at z=13.5 and 17.3 in 7487. The old bridge ended at z=6.05, deck 14.42, over land at 9.6. Cause: bed_half 3.5 was applied, but the baked channel lies about 3 south of the middle of the cell and is 9 wide with its banks; tests/test_rivendell_river.py assumed it centred, so it passed. The third of a room given up by 119699 and 7487 (decision 2026-12-25) is in the bake. The water mask is dry at x=0..6, z=-1..7 (land 9.1-9.8, under the level 10.0), between the foot of the great fall and the bridge; not yet seen in a picture. Without a bake: fix/rivendell-bridge-bank-1230 @ b2cf3ae31b, the bridge 2.85 longer, its end at z=8.9 on land 14.45. test_rivendell_small and test_rivendell_river pass (15); the landing gate, a review and a picture are missing. Proposed, needs a bake, waits for the user: the south edge of the river goes from z=7.5 to about 4.5, and from there one green slope of about 45 degrees rises to the end of the bridge at z=9; the dry gap is filled with water. The falls, the shelf, the river level and the rooms stay. No existing hand row that shifts a channel sideways was found; it may need bake code.

## State 2026-12-30, 23:10: handed over for the next planned bake

Branch feat/733-open-valley-1230 @ ccb6fac0e2 (holds the unlanded fix/rivendell-bridge-bank-1230). Landing gate passed, needs a bake: 3, 3l, 5, 5h, 6e, 6w, 7, 7k, 7p, 7s, 8, 8f, 8i, 8s, 8w, world. Never baked: the pictures are of a trial pasted into the shipped land (storage/topics/rv-valley-1230, before/ and after10/).
One fresh review (review/REVIEW.md there, on a186acdf30). Its must-fix, a document line, is done. Its finding 2, dry middles of 7135, 6945 and 6944, was a fault: the stream now runs through them, with a test; that change and the merge of main came after the review and passed the gate, not a second review.
The four pictures of this exact shape went to the user on 2026-12-30; no answer yet. "Looks much better, keep working!" was said of the version before.
After the bake: run tests/test_laid_ground.py and tests/test_rivendell_river.py on the baked land (skipped until then), take the four views again, look at the patch's north-west corner.
Known and left: gravel round the house (the moor behind rises 9), angular rock by the falls, the paved path ends at 7487 ("there is no way to climb down it"). Asked of the user: order finer materials for the house from the Graphics session.
