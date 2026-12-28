---
id: "FIX.1729"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "stairs_smoke green and red without the turn back"}
topic_plan: "self"
fast_check: "stairs_smoke"
deep_check: "way_placement_smoke"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake maintenance"]
landed: "545404fa1eb2 2026-12-25"
landed_work: "71cebe3ea2be"
review: {"reviewer": "fresh reviewer FIX.1729", "model": "sonnet", "day": "2026-12-25", "sha": "545404fa1eb2", "verdict": "land", "check": ["stairs_smoke"], "source": "storage/bake-review-1221/review-FIX1729.md", "topic": {}, "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97", "landed": "545404fa1eb2 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1729 — The winding stair of the Last Homely House's northern entrance (105225) stands where people stand: stairs_smoke is red on main
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In a stretched room of any shape, a way up or down and the openings cut for it are drawn at their true size.
- stairs_smoke is green and fails when the turn back is removed.
- Ways in unstretched rooms of scale 1 are drawn as before.
- No bake is needed.

## Validation

stairs_smoke (made-up stretched rooms; red without the turn back), way_placement_smoke, scripts_compile_smoke.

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

## Finding 2026-12-25

tests/stairs_smoke.gd on main 103a4ca853 (the morning's bake): 'Room 105225 winding up INDOORS: walls inf props 7.83 spots 0.00 where people stand [(0.0, -3.0)], in [P: (-3.02, -6.05), S: (3.2, 3.2)]', 518 checks, 1 failed. The same test is green on three branches made before that bake (3c7cd19f0b, b0b38a1bad, 9cc4fe5d35) and red on fix/bugfixing-joint-1225c, which contains it: so it came with the bake. Likely, not proven: the Rivendell plan of 24 Dec made the room two cells wide (393.5, -21.5, 2x1 in the town, layout_hand) and moved 105224 above it, so the stair to 105224 now lands on the standing spot north of the middle. Acceptance: the stair leaves the standing spots free, still meets the room above, the plan's cells stay; stairs_smoke green. No limit or exception in the test.

## Taken 2026-12-25

The session Bake maintenance takes this ticket (its message to Bugfixing, about 13:00); Bugfixing does not work on it.

## Cause, measured 2026-12-25 (Bake maintenance)

105225 is 2x1, so its view is scaled 2 along x. In that view the winding stair is built 3 units wide: `LocalSpaceRoot.unstretch_by()`
turns back props, mobs, signs and plants, never the way's pieces, so the stair is drawn about 6 m wide and covers the spot (0, -3).
The test is right. FIX.906's bake side places ways as if the game turned them back to true size. Fix in the game, not the bake:
turn a way back about its spot in every stretched room, with the openings cut for it above and below. No bake.

## Independent review 2026-12-25 · 545404fa1eb2 · fresh reviewer FIX.1729

- reviewer: fresh reviewer FIX.1729
- model: sonnet
- day: 2026-12-25
- sha: 545404fa1eb2
- verdict: land
- check: stairs_smoke
- source: storage/bake-review-1221/review-FIX1729.md
- recorded_by: 29a42101-26b3-5da6-908d-7615aaec9d97

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
