---
id: "FIX.375"
kind: "fix"
status: "done"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The sides in the measured table look closed at eye height, and no side with an exit is closed or narrowed"}
topic_plan: "self"
fast_check: "tests/test_closed_sides_look.py"
deep_check: "bake, whole-map count of closed sides, pictures"
implementers: ["Mapedits", "c6c9811a-82aa-45a9-bad3-5069b77dd55f", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "c68fc8108cc3 2026-12-23"
review: {"reviewer": "fix375-review-5", "model": "opus", "day": "2026-12-22", "sha": "a16eab64f86f", "verdict": "land", "check": ["test_closed_sides_look.py"], "remaining": "11435 south and 117141 west are not cured; 5443 north and 5444 south were not looked at; stouter fence posts need a model; pictures after the bake", "source": "arch: storage/mapedit-batch/1221/wave3/fix375/REVIEW-5.md; it said FIX FIRST for one test limit only, no new review needed; that limit was changed in d303cbfbbc by the user's word", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f", "landed": "c68fc8108cc3 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.375 — Sides without an exit look open and walkable (Greenway hills, the Greyflood fields; MAPEDIT.345, 349, 369, 382, 403, 406, 407, 410, 411)
## Goal and scope

Sides of rooms with no exit read as open, walkable ground (Old East Road 117097 N/S, Rolling Hillocks 120267 N, Deep Valley 120799 S, Uneven Hillside 122636 S, the Greyflood field line 11482/11425/11426/11435/11432 S and W). A side without an exit must look closed (border, slope, brush) per FEAT.141/FEAT.155's exit and opening rules.

From the in-game requests MAPEDIT.345, MAPEDIT.349, MAPEDIT.369, MAPEDIT.382, MAPEDIT.403, MAPEDIT.406, MAPEDIT.407, MAPEDIT.410, MAPEDIT.411 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- Every listed side without an exit shows a closed side; the rule holds map-wide (side-look check), not per room.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

Named checks: a new test: test_closed_sides_look.py (to be written by the fix: every side without an exit draws a closed side, as a rule over all rooms).

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

## State 2026-12-17 (old-bugs pass, batch 4): open, skipped

Not a small fix: the bug class (a side with no exit reads as open ground) is the closed-side look across land stages, owned by
FEAT.226 (landform field: "every closed side gets a face or a slope that reads closed"; it names this ticket as one it closes) and
FIX.1193 (an exit opens its side, a side with no exit shows a blocker, never a bare gap; depends on this ticket). Rules: ADR 0035
(a closed side is natural land), 0052 (exits alone decide passage), 0053 (a closed side between different land is abrupt; inside one
body of connected rooms the land stays smooth). The same-land case (the Greyflood field line, field against field with no exit)
is not settled by 0053 rule 6 ("the side follows the words"). Next: FEAT.226's hills phase with a bake; no second system here.

## Capture

Capture rooms: 117097, 120267, 120799, 11482
Look from the south at the north side of 117097, then from the north at the south side of 120799.

## Map-edit package 2026-12-21

The map-edit wave of 2026-12-21 measured the sides that still read as open. "Closed at H" is the share of the side where a piece or the land stands H over the room's floor.

| Side | Ticket | Closed at 1.0 | Closed at 1.7 | Widest gap at 1.7 |
|---|---|---|---|---|
| 11425 south | MAPEDIT.406 | 93% | 37% | not noted |
| 11426 south | MAPEDIT.407 | 96% | 59% | 3.0 |
| 11435 south | MAPEDIT.410 | 75% | 28% | 11.5 |
| 11432 west | MAPEDIT.411 | 78% | 65% | 1.5 |
| 11031 south | MAPEDIT.893 | 96% | 43% | not noted |
| 5443 north, the same line as 5444 south | MAPEDIT.700, 745 | 96% | 43% | not noted |
| 117141 west | MAPEDIT.751 | 15% | 0% | whole line |
| 99326 east | MAPEDIT.1104 | 100% | 50% | 4.0 |
| 106078 west | MAPEDIT.1062 | 78% | 40% | 9.5 |
| 116659 north | MAPEDIT.1322 | 9% | not noted | not noted |

Cause, read: `closes()` at `bake/side_pieces/side_pieces.py:742` tests the piece's own height, not its height over the room's floor. `gap_rule.py` has CLOSE_H 1.0 and GAP_MOST 0.9. Raising CLOSE_H alone fails: the courses are only 1.2 to 1.6 high and must rise too. Where the land falls at the line (117141, 116659), the course ends under the room's rim.
The user on 11031 (MAPEDIT.893, 2026-11-16): "Its too low, should never be used as exit separator or side really".
Acceptance: on every side above, the tops stand at eye height over the higher of the footing and the room's floor, with no gap over 0.9. 106078 west is closed on both sides of its doorway, and the doorway is free. 99326 east may read closed already, so take its picture first.
A second cause for the same symptom: `compose()` in `side_compose.py` drops a thicket or a ditch named in the words on a ridge or escarpment side (120846 east, MAPEDIT.596; 120827 west, MAPEDIT.595), and `HAND_KINDS` in `side_hand.py:24` has no ditch. Without the two hand lines, 120846 east must lay bramble and 120827 west a ditch or bramble.
Also add 112982 north (MAPEDIT.952) and 7013 south, whose widest gap is 3.5 (MAPEDIT.111).
Not this cause: a side closed by a drop (MAPEDIT.1063). That is FIX.1350.
Moved here from FIX.1350 on 2026-12-22: 14517 north (MAPEDIT.979, the user, 2026-11-17: "north is not blocked"). It is no drop: beyond the line the land stands 0.2 to 7.3 over the room's floor (9.54) and only 6% of it steps down. It is 81% closed at 1.0, with two gaps of 3.0, on the shipped world of 2026-12-22. Its picture comes first. Capture line: `m979:14517:side:north`

Capture lines: `m406:11425:side:south`, `m407:11426:side:south`, `m410:11435:side:south`, `m411:11432:side:west`, `m700:5443:side:north`, `m745:5444:side:south`, `m751:117141:side:west`, `m893:11031:side:south`, `m1062:106078:side:west`, `m1104:99326:side:east`

## Built, not ready 2026-12-22

Branch fix/375-closed-sides-1222 @ ba5d100886 closes a side at eye height (1.7 over the higher of floor and footing, no gap over 0.9), by the land or by a raised course; the rule is in bake/side_pieces/side_rise.py. Measured offline: failing sides 12501 to 4262 of 14437, of which 3183 are drops (FIX.1350); pieces +5.5%. Not ready: (1) 310 failures in the offline stage, cause not found; (2) one doorway gets narrower (110553 east, 2.0 to 1.39) and 110582 east gets more pieces in it; (3) on closed field sides an unbroken course at eye height goes from 20% to 87%, so open plains may read as a maze. The design question of (3) is with an adviser; no bake before it is answered and pictures exist. MAPEDIT.979 (14517 north) belongs here.

## Design decision 2026-12-22 (Fable, reversible, until the user has seen pictures)

Every closed side: closed at 1.7 over the higher of floor and footing, no gap over 0.9. On open land (both rooms FIELD, ROAD or BRUSH, no drop) three limits on top: - No piece tops more than 2.6 over its own foot, except trees, forest edge and rock faces; 90th percentile of field sides at most 2.6. - A drystone wall, field fence or fence that words, place or hand do not name stays at 1.5 or lower, and bramble behind it closes at eye height. Named ones may rise to 2.0. - A foot more than 0.8 under the floor is not stretched further; the rest is land or drop work. Why: the courses on open land stand already, unbroken but too low; the complaints are on exactly such sides. The rule adds height, not new lines. Unlimited, unnamed walls and bramble in dips became towers. Only if pictures read as a maze: wordless field against field is closed by the land itself, as its own ticket. For the user, with pictures: whether fields closed at eye height are still open country; whether a hedgerow may stand unnamed on farmland; the wording "not taller" in ADR 0499, which conflicts with "Its too low, should never be used as exit separator or side really" (MAPEDIT.893). Capture rooms: 11482 west, 11031 south, 117097 south, 11435 south, 117266 west, 120760 south, 11425 to 11482 from above, the largest open field block from above and at eye height.

## State 2026-12-22: built on the branch, waits for FIX.1350

Branch fix/375-closed-sides-1222 @ fdd8ead07a, not in the 13:00 bake of 2026-12-22. Offline stage: 0 failures; failing closed sides 12501 on main, 4688 now, 3251 of them drops (FIX.1350). 0 of 5424 doorways narrower than on main. Not baked, not reviewed, no pictures. Decided by the map-edit session, reversible until the user has seen pictures: bramble behind a low unnamed wall only on sides without an exit; no stretching where the foot is more than 0.8 under the floor (about 349 dip sides stay low). Fences stand at 2.0 (data/course_heights.json) whether named or not, after the user's words on MAPEDIT.901: "make the fucking fence higher. like 1m high at least. and thicker". The 1.5 limit is for drystone walls only. The branch still has unnamed fences at 1.5; to change. Next: after FIX.1350 is on main, merge it, join the two height rules, change the fences, one offline run, a fresh review, the next bake.

## Note 2026-12-22

2026-12-22: joined with FIX.1350, reviewed (FIX FIRST), points done @ ac1c69a586 on fix/375-closed-sides-1222. Fences 2.0 high everywhere and 1.6 times as deep across the line; seen straight on the posts are no wider, that needs a stouter model. Before hand-over: merge the landed main after the bake of today, one stage run on its land, side_draw_smoke. For the next bake.

## Paused 2026-12-22, how to go on

Branch fix/375-closed-sides-1222 @ ac1c69a586, not handed over; out of the 22:00 bake of 2026-12-22. It merges without conflict with everything in bake1300 (one shared file, side_small.py, separate places); test_side_holds and test_side_pieces pass on that merge, test_side_small and test_side_frames need the models of the test machine. Next, once bake1300 is on main: merge main, run wave3/fix375/work2/later.sh on the new land (10 min), side_draw_smoke and the side tests, then PLEASE LAND with the three lists of REPORT-4 part 4.

## On the new main, 2026-12-22

Branch fix/375-closed-sides-main-1222 @ 44d0599d3a, one commit on main 89cca6448a; it replaces fix/375-closed-sides-1222. Side stage on the land of bake1300: 0 failures, sides open at eye height 12420 to 4782 of 14360. Python tests and side_draw_smoke (960 checks) pass. Fresh review: nothing wrong in the code, one number in the way: d_soft_closed's lower limit 3000 in tests/doors_census_ratchet.json, the count falls to about 2402; asked the user for 2000. Not cured: 11435 south, 117141 west. Reports: <storage>/mapedit-batch/1221/wave3/fix375/REPORT-5.md, REVIEW-5.md.

## The user's answer, 2026-12-22

Asked whether the lower limit of low closed sides (d_soft_closed in tests/doors_census_ratchet.json) may go from 3,000 to 2,000, the user said: "Yes, 2,000". Done on fix/375-closed-sides-main-1222.

## Independent review 2026-12-22 · a16eab64f86f · fix375-review-5

- reviewer: fix375-review-5
- model: opus
- day: 2026-12-22
- sha: a16eab64f86f
- verdict: land
- check: test_closed_sides_look.py
- remaining: 11435 south and 117141 west are not cured; 5443 north and 5444 south were not looked at; stouter fence posts need a model; pictures after the bake
- source: arch: storage/mapedit-batch/1221/wave3/fix375/REVIEW-5.md; it said FIX FIRST for one test limit only, no new review needed; that limit was changed in d303cbfbbc by the user's word
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
