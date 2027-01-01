---
id: "FIX.1890"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "each closed water side over an empty cell has its ground at or over the water, or a reason from the words"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_mountain_banks"
deep_check: "python3 tools/low_banks.py on the next kept bake"
track: "Bugfixing"
landed: "7297b85f804a 2027-01-01"
landed_work: "dbb70b0db303"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing laptop", "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "session fix-1895-1890"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2026-12-31", "sha": "dbb70b0db3", "verdict": "land", "check": ["test_low_banks.py"], "remaining": "Review 370 says to keep this ticket open at landing despite the commit footer.", "source": "<storage>/topics/bugfixing-1230/reviews/review-370.md", "landed": "7297b85f804a 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1890 — Empty land beside a river stands under the water (closed sides over empty cells)
## Goal and scope

Request: split out of FIX.1845 on the lead session's word, 2026-12-26 (cause C of its count).
Outcome: land in an empty cell beside a river does not stand under the water, unless the words say so.
Cause as found: outside the mountain share nothing holds empty land up beside water (bake/mountain/field.py bank_floor()), and
bake/water/water_bake.py closed_side_banks() raises only within water_verdict.DROP_MOST. Which of the two stops 16335 west is not established.

Closed water sides found low over an empty cell on the kept bake (tools/low_banks.py), 36:
16335 W, 16454 N, 8197 S, 8196 S, 18518 E, 118771 E, 14635 W, 16463 E, 269 S, 7722 S, 16462 E, 262 S, 7704 W, 14707 E, 71268 E,
13695 N, 14721 W, 5566 N, 21855 W, 13781 W, 11218 S, 118439 W, 7606 W, 96426 N, 118832 E, 21854 W, 1058 N, 118440 W, 11894 W, 8554 N,
11148 N, 104666 S, 2187 N, 118438 W, 4808 S, 18495 E.
16464 east is left out: the user's own fall. 262 south is a side the FIX.1789 raise touched.

## Acceptance

- Each listed side has its bank at or over the water, or a named reason from the words; whole-map count before and after.
- A rule test is red before and green after.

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

## Look again after the next bake, 2026-12-26

262 south: the surface stage lowers its bank from 46.2 to 38.5 under water at 40.88 on the kept bake. That bake is older than FIX.1789, which raised 87 and 760 to 41.0 and closes the bank south of 262, so check it again on the next one before any work.

## Cause 1 tried and stopped, 2026-12-26 (branch claude/fix-1890-mountain-banks-fa5a6d, WIP, not to be landed)

Cause 1: the mountain's banks took only deep water, so shallow streams (16335, 16454) got none. Adding every non-marsh, non-lake water room cures both, but raises land over lower neighbours and one troll-cave door footprint (north of 119109). One attempt at the root: a point already takes the nearest water room's level (ties to the higher); added a cap, so that where a lower room is nearer than that water the land is not raised over that room's floor plus the bank's rise (bank_floor()). Measured with the mountain field built on the kept inputs, today's rule (deep water only) against the new one. The inputs lack the coarse water share: today's rule reproduces the kept relief on 99.55 percent of points. Crag noise is included in these numbers (BANK_CRAG, up to 6 units; the first list left it out). - Land falling against today by more than 1: 1152 points, by more than 3: 988, deepest 28.8 (beside 8512, water 8553). - Closed water sides low by low_banks' measure (field change added to the final grid): 71 to 70, but two newly low: 264 west and 266 south. None was wanted, so the attempt stops here. - 8187 unchanged (no trench). 16335 west -23 to +4, 16454 north -15 to +3. - Rooms closed in (over 10 on every closed side): 33 today, 21 new, one of them new (16434). Door footprints on raised land: none. - Water edge points under level+0.5: 781 today, 776 new. Places where a room over 3 lower is as near as the water: 40. Open: find why 264 west and 266 south lose their bank (a lower room nearer than the river beyond the edge is the suspect, not verified). test_mountain_native.py was not run on this change. Full output: the bugfix-1226 storage folder, 1890-nearer-room-measure.txt.

## Why 264 west and 266 south read as low, 2026-12-26 (replaces the suspect named above)

It is not the cap and not the part-raise: it is how the measurement put the field change on the final grid. In the mountain field itself the land at the low points stays over the water. | side | water level | land before banks | today: bank least, land | new: cap, least, land | land over water, new | |---|---|---|---|---|---| | 264 west | 36.00 | 46.31 | 48.33, 50.66 | room 89 at 37.50, 39.20, 46.31 | +10.3 | | 266 south, point 1 | 31.75 | 34.00 | 41.30, 41.95 | room 93 at 33.81, 35.51, 36.16 | +4.4 | | 266 south, point 2 | 31.75 | 35.62 | 41.30, 41.16 | room 93, 35.51, 35.62 | +3.9 | The final grid there stands far under the field (38.5 and 34.3, cut near the rooms by the surface stage), so subtracting the field's fall from it gives land under the water. Cutting the final grid only where the new field stands under it makes no side newly low (105 to 101 on that stricter base). Neither is the surface stage, so the real result is not known until a bake. Rooms list: all 4283 capped points are capped by rooms of map z 0; decks and aloft rooms are not in it. Large falls (8553 beside 8512, 263 beside 717): the water's edge is as today; the falls are 5 to 12 field steps from the water, toward the lower room, where the land ends at the water's level in the median and up to 16.9 under it (8553). 16434, newly closed in: the shallow stream 16476 (78.4) stands 5 over it within reach, and the crag noise on the bank adds up to 6.

## Cause 1 taken as a part, 2026-12-26 (claude/fix-1890-mountain-banks-fa5a6d @ f65812f712; replaces 'WIP, not to be landed')

The lead takes the shallow stream banks as a part. 264 west and 266 south read as newly low only because the measurement added the field change to a final grid the surface stage had already cut: in the field itself 264 west has land 46.31 over water 36.00, 266 south 36.16 and 35.62 over 31.75. The large falls lie away from the river's edge, toward the lower rooms. Look again after the next bake: 264 west, 266 south, 262 south, 16335 west, 16454 north, 8210, 8553 beside 8512, 263 beside 717, 16434, and the counts of tools/low_banks.py (kept bake 20261226-023043: 71 closed sides low).

## Independent review 2026-12-26 · f65812f71236 · independent subagent a08ee442

- reviewer: independent subagent a08ee442
- model: claude-opus
- day: 2026-12-26
- sha: f65812f71236
- verdict: land
- check: test_mountain_banks.py, test_mountain_native.py
- remaining: Part only, no Fixes line: shallow streams have banks and banks no longer fill the ground round lower rooms. Most of the 36 listed sides stay; the whole-map count and 264 W / 266 S need the next bake. No test asserts that _window() passes rooms= or fine_stamp() uses banked_rivers(); bake/folders.json's reason for land importing bake.water.marsh omits the new use.
- source: LAND as part, nothing blocking: no other storey caps (rooms are those stamped on storey 0, no decks or aloft); the water's edge holds, land behind it toward a lower room can lie under the water. Landing gate on this SHA red only on the two known from 1226d (props_smoke 7 trees_1119, test_look_ahead 9).
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Classes B and C in pictures, 2026-12-26 (world before this fix)

Eye level in the water room toward the side, and one view from above: 7722 south, 8554 north, 14707 east, 71268 east. My reading on all four: no water stands in the air, no water edge shows, and the land at the side rises from the water as a bank. A hole behind that crest cannot be judged from these two views. Sheet: the bugfix-1226 storage folder, 1890-pics/sheet-BC.png.

## Counted and seen after nb3 (main e741f3eda2, 2026-12-27)

64 low sides of 1134 closed water sides; 77 dry rooms under the water beside them (that is FIX.1939, on hold). 16335 W, 16454 N, 264 W and 266 S are out of the list and show a bank in pictures. 262 S (2.41), 7722 S (2.50), 7704 W (1.94), 8197 S (13.88) and 8196 S (12.31) are still in it; 262 S and 7722 S show a bank from the water, the low land lies behind it. 8210, 7529, 7650, 263 and 8553 show no fault from above. 8512 from above shows a pure black strip in the rock on its west: closer views ordered, cause unknown. Pictures: storage/bugfix-1226/after-nb3-pics.

## Closer views of 8512 and 14958 (main e741f3eda2, 2026-12-27)

8512 west from the ground: rock wall with a dark cave mouth, no hole seen; turned by 90 degrees from above the black strip is gone, so it reads as the unlit back or top of the tall wall (cause not proven). 14958 east: a tall snowy cliff with the trail's steps up it, no fault. 8553 south: a bank rises from the water. Open part: the 64 low sides counted above, FIX.1939 on hold. Pictures: storage/bugfix-1226/after-nb3-pics2.

## Note 2026-12-31

31 Dec, measured on main 96c9af9449: 61 of 1134 closed sides low, only 1 with a hanging point: not worth a bake of its own, rides along. Detail: storage/topics/bugfixing-1230/w12-water.md.

## The user's rule for land, banks and rivers, 2026-12-31

The user, 31 Dec 2026, asked whether the walked land should come down together with a lowered river: "In theory, not? Do you mean the banks - then they might raise and there would be a valley for the river. The land in the valley either stays the same or goes down. The banks may do as they like, but not go below water level + epsilon". Reading of it, by the Bugfixing session: storage/topics/bugfixing-1230/o5-water/PLAN.md, last part.

## Note 2026-12-31

31 Dec: only partly covered by fix/water-one-level-0101 (one commit says Fixes: FIX.1890, that is too much). Reopen it at the landing if the trailer closes it: land more than 3 under a stream on a ledge still gets no bank.

## Independent review 2026-12-31 · dbb70b0db3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2026-12-31
- sha: dbb70b0db3
- verdict: land
- check: test_low_banks.py
- remaining: Review 370 says to keep this ticket open at landing despite the commit footer.
- source: <storage>/topics/bugfixing-1230/reviews/review-370.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
