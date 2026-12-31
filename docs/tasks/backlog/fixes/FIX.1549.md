---
id: "FIX.1549"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A way whose words say slope keeps a slope"}
topic_plan: "self"
fast_check: "own test on the branch"
deep_check: "landing gate"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/climbs-bake-1231"
worktree: "mume3d-bf-2368"
stage_note: "worker D5, bake after 12-31"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/climbs-bake-1231", "started": "2026-12-31T08:49:18Z"}
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Laptop Stabilization"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "da1f3896ea", "verdict": "land", "check": ["test_way_plate_fit.py"], "source": "<storage>/topics/bugfixing-1230/review-360.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.1549 — A way down whose words say slope is shrunk to a hole when its room has no place for it (115143 down)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A way down whose words say slope keeps a slope when its room has no place for it, not a hole (115143).
- The user has seen it before it lands.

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

## Found 2026-12-23 (Stabilize, comparison after bake1300)

115133: 'A steep, wide slope leads down from the forest'. Both way records say slope; plate_fit.fit_on() shrinks it to the small way 'hole'. MAPEDIT.995 (55e0a88c39) put the room back in the world. Done when a slope by words stays a slope when fitted small. No picture taken.

## State 2026-12-23 (Stabilize), NOT handed over

Branch fix/1549-worded-slope-stays-1223 @ b55cbb5307: a doorless way whose words say slope keeps a slope of 1.1 x 1.25 instead of the hole. 71 Python tests green. 9 drawn ways change (8482 101262 107350 107981 112068 114315 115143 118810 119344), 3 as arrows only (8350 9513 111423). Held back: 4.6 down over 1.25 is a chute, not the 'steep, wide slope' of 115133; it needs a look, or more room on 115143's plate. Also open: the found_gd copy of the rule, vertical_ways_census, and 12 doored ways that keep their trapdoor though their words name a slope (651 8176 15186 16162 18398 104540 113938 118728 118855 119216 120482 121451), several only as scenery.

## Note 2026-12-30

The branch fix/1549-worded-slope-stays-1223 never landed: update it to today's main for the next bake, or drop it.

## Note 2026-12-31

31 Dec: main 2081f0838b, 115143: no slope or hole seen in a view to the north and down (v1549.png, same run): the view does not judge it.

## Note 2026-12-31

31 Dec: brought to today's code, fix/1549-worded-slope-0101 @ da1f3896ea, not merged: 9 drawn ways and 4 arrow-only ways change from a hole to a slope 1.1 wide (115143: run 1.45 over a drop of 4.6, 73 degrees). Review 360 asked. Waits for the user's word, as its acceptance says; a picture needs a bake.

## Independent review 2026-12-31 · da1f3896ea · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: da1f3896ea
- verdict: land
- check: test_way_plate_fit.py
- source: <storage>/topics/bugfixing-1230/review-360.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

The user, 31 Dec, to 'May I put the narrow slopes into the next planned bake and show you the pictures afterwards, instead of before they land?': 'Yes'.
