---
id: "FEAT.733"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.733 — Rivendell's valley: the miniature stands in an open green valley, not in a slot between two cliffs (first and most critical part of Rivendell)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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
