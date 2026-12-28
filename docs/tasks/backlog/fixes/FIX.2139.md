---
id: "FIX.2139"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The barn takes no material from the hut; cellars of the same house still borrow"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
review: {"reviewer": "independent Opus reviewer (fresh, read only)", "model": "opus", "day": "2026-12-28", "sha": "ee7c211e0d29", "verdict": "land", "check": ["test_readings_materials.py"], "remaining": "after the bake: 1958, 1959 without stone walls or flagstones; 120750 whole room", "source": "storage/bugfixing-ten-1227/review-2139.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-1228b"
worktree: "bugfix-lead-1227"
stage_note: "handed over @ 8825646e20, needs a bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-1228b", "started": "2026-12-28T12:36:30Z"}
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
