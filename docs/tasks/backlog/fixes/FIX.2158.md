---
id: "FIX.2158"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The canvas and leather rooms wear cloth roofs, log rooms without a stated roof wear thatch, stated and planned roofs stay"}
topic_plan: "self"
fast_check: "wall_look_roof_smoke, elven_lids_map_smoke"
deep_check: "Landing gate and pictures of 1585 1587 1590 581 582 and other peoples' tents"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "b597d039ab34 2026-12-28"
landed_work: "20b655e03af1"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2158 — Elven tents (1585-1588, 1590) and the shepherdess' log cabin (581, 582) get grey slate roofs: cloth and thatch instead
## Goal and scope

Request: found 2026-12-28 by the House kit worker in the trial pictures of FEAT.842 and FEAT.848.
Outcome: rooms whose walls are read as canvas or leather wear a cloth roof, and log rooms whose words state no roof wear thatch. 36 cloth or leather rooms wear house roofs today, five of them elven (1585-1588, 1590).
Depends on: none; branches from bake/nb5-1228.
Constraints: a roof the room's words state wins; planned elven roofs, house models and kit crowns win before this rule. FEAT.861 owns the interiors of 15005 and 15006.

## Acceptance

- The 36 canvas and leather rooms wear a cloth roof in the game.
- Log rooms with no stated roof wear thatch, not the elven slate.
- A stated roof (113409 and 113486 shingle) and every planned elven roof stay as they are.

## Validation

Smokes: wall_look_roof_smoke, elven_lids_map_smoke.

Capture rooms: 1585, 1587, 1590, 581, 582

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

## Seen, 2026-12-28 (trial bake for FEAT.842/848)

Pictures <storage>/topics/feat-842/trial/1592-wide.png, 1602-play.png, 581-play.png. The five cloth tents of the elven village have wall_look canvas, but a slate tile roof with elven gable boards stands on each; their reading says roof timber (implied) and kit_roofed true. The planned elven roofs skip them on purpose ('a tent is its own cover', house-parts.md), so the older roof drawer still covers them. Same data on main before FEAT.842. The kitchen 582 of the log cabin has the same slate roof over its log walls when seen from 581, while the cabin's outer model has thatch. Acceptance: each tent is covered by cloth, the cabin by thatch as outside; no other elven roof changes. To find first: which drawer picks slate for an elven room without a planned roof, and whether other tents and log rooms on the map are hit. Capture rooms: 1585 1587 1590 581 582.

## Cause and reach, 2026-12-28

Cause: rooms without a planned roof get the older lid; src/runtime/rooms/map_roof.gd picks 'elven' slate from the culture alone and never reads wall_look. Reach: 36 cloth or leather rooms wear a house roof (5 elven slate, 31 of other peoples by chance), and 6 log rooms the elven one (581 582 15005 15006 113409 113486). Traced in code and data, not run. No cloth roof look exists. Proposal: a plain cloth cover in map_roof.gd chosen from wall_look canvas/leather for all 36; the cabin's thatch from its outer model as a room crown. map_roof.gd is changed on integration/rivendell-valley-1228 (Codex), so this starts after that lands. The user decides whether all 36 tents or only the 5. <storage>/topics/fix-2158/cause.md

## Note 2026-12-28

f7bb196960: two reviews found no blocker; 7 of 7 roof smokes passed on the rented machine (12:00), no elven tent or log cabin left in slate on the real map. Pictures and gate wait: the base bake/nb5-1228 does not compile (closed_bays.gd:41, 'unit' undeclared; told Bake, board ae2c84f40655). Reviews and cause: storage/topics/fix-2158/.

## Note 2026-12-28

Pictures of 1fbbaa8baf (storage/topics/fix-2158/shots/): cloth roofs on the tents of 1585 1586 1587 1590, 118491, 113431, 12859; no slate left. Not handed over yet: the lid is a blank flat sheet beside the folded walls, and neighbouring tents' different rises leave a step and a crack. Second round: folds, seams, sag, one rise.

## Note 2026-12-28

Handed over to Bake 2026-12-28: fix/2158-tent-roofs-1228 @ 0735e9644c, after nb5. Tests 5 of 5, landing gate 37 of 37 (1 waits for the bake). Pictures of the second version looked at: canvas with seams and folds, no crack between cells. Open: look at the thatch of 581 and 582 after nb5's bake.

## Note 2026-12-28

581/582 looked at after nb5 (2026-12-28, b2fca0e28d): thatch over both rooms. storage/topics/fix-2158/shots/v3. Village seen whole at 1592-wide: tents canvas, houses green.

## Note 2026-12-28

Landing gate PASSED at b2fca0e28d (merged with main a3dc2e22ee), handed to the coordinator 2026-12-28, no bake.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
