---
id: "FIX.1712"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "109512 and 109516: the way meets its opening after the bake"}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "landing gate and the picture or count named in the verification"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a"
worktree: "mume3d-bf-1776"
stage_note: "The work is on main since 25-26 Dec, but no landed commit named the ticket; the third batch will name it, then only review and check are left."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a", "started": "2026-12-27T08:24:55Z"}
---

# FIX.1712 — Troll Warrens 109512 to 109516: the ceiling hole is 6.2 m off its climb (the room above covers only the east half)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 109512 and 109516: the way meets its opening after the bake.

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

## Same fault as FIX.1707

Cured with FIX.1707 on fix/1707-warrens-hole-1225; close it with that ticket after the bake.

## Capture

Capture rooms: 109512, 109516

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h109512.png h109516.png: hole, rope and stair stand inside their rooms. That the way meets its opening in the ceiling cannot be seen from above; not judged.
