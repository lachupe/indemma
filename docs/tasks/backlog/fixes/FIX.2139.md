---
id: "FIX.2139"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The barn takes no material from the hut; cellars of the same house still borrow"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "ee7c211e0d29 2026-12-29"
landed_work: "8825646e2054"
review: {"reviewer": "independent Opus reviewer (fresh, read only)", "model": "opus", "day": "2026-12-28", "sha": "ee7c211e0d29", "verdict": "land", "check": ["test_readings_materials.py"], "remaining": "after the bake: 1958, 1959 without stone walls or flagstones; 120750 whole room", "source": "storage/bugfixing-ten-1227/review-2139.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "ee7c211e0d29 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake: 1958, 1959 without stone walls or flagstones; 120750 whole room; a review of what landed (2 commit(s) with changes after the judged ee7c211e0d29); camera unclear: the text of FIX.2139 names FEAT.842; say whose request it is with task_index.py set FIX.2139 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 The barn takes no material from the hut; cellars of the same house still borrow"
---

# FIX.2139 — A building's walls and floor are borrowed through a trapdoor from another building: the barn 1958/1959 takes the stone of the hut 1962 and the stairs 116627
## Goal and scope

Request: found 2026-12-28 in the study of FEAT.842; no words of the user.
Outcome: a room without words about its walls or floor borrows only from its own building, never through a way down into an underground passage
and up into another building.
Seen: 1959 Storage Chamber (a barn) has walls dressed_stone "as Abandoned Hut, 3 steps away" and floor flagstones "as Stairs, 2 steps away";
1958 has the same floor. The way is 1959 down, 1960, 116627, up to 1962.
Fact and owner: tools/readings_materials.py `building_walk`: a way down is skipped only when the target's name says cellar.
FEAT.842 cures these two rooms by hand rows; this ticket is the rule. The file is also changed on integration/rivendell-valley-1228.

## Acceptance

- The walk does not pass from a building through an underground passage into another building; cellars of the same house keep their rule.
- The rooms whose materials change are counted and listed before and after, and a sample is read against their words.

## Validation

Checks: tests.test_readings_materials.

## Independent review 2026-12-28 · ee7c211e0d29 · independent Opus reviewer (fresh, read only)

- reviewer: independent Opus reviewer (fresh, read only)
- model: opus
- day: 2026-12-28
- sha: ee7c211e0d29
- verdict: land
- check: test_readings_materials.py
- remaining: after the bake: 1958, 1959 without stone walls or flagstones; 120750 whole room
- source: storage/bugfixing-ten-1227/review-2139.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
