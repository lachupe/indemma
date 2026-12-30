---
id: "FIX.2306"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance points hold in a test that is red before the cure"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8dd004256a70", "verdict": "land", "check": ["test_finds_updates.py"], "source": "storage/topics/bugfixing-1224b/review-independent-174.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-2306"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2306", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:58Z"}
---

# FIX.2306 — Applying play updates replaces lists, so one player's update can wipe the rooms another player found
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Applying a second player's update keeps the rooms and lines the first one added.
- An older client's update removes nothing main has gained.
- An existing creature whose race or side changes is shown for review instead of written.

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

## Note 2026-12-29

Found 2026-12-29 on the first real apply (542 updates, five installs). tools/finds_updates.py deep_merge replaces lists, and a client sends its whole 'rooms' and 'sources.seen' lists laid over the data it started from: taking install B after install A removes the rooms only A saw, and an older client removes rooms main has gained. build_rows then shows these as conflicts though nothing disagrees (131 of 242 rows). A client also sends the 'model' it was shipped with, which would undo newer body choices on main. Acceptance: room, name, line and flag lists are joined, main's first; seen and examined stay one record each, since the game reads only the first; a shipped model that comes back is ignored; rooms not on the map, passing states (ridden by, fighting, lying stunned) and players' names stay out; a name that is another creature's own entry is not added as an alias. Test in tests/test_finds_updates.py: two installs with different rooms for one thing, both kept. The one-off script that did this by hand: <storage>/finds-updates/build_2026-12-29.py. Seven updates wait undecided in keep/ (six containers and furniture, which FIX.2224's filter covers, and 'dwarf', several dwarves under one name).

## Note 2026-12-29

Second trap, 2026-12-29: joining every install's room lines under a generic name mixes races. 'innkeeper' got one dwarven innkeeper's line and tools/mob_sides.py then made the entry a dwarf (fixed by hand on fix/innkeeper-race-1229). Acceptance adds: after an apply, tools/mob_sides.py is run, and an existing creature whose race or side changes is shown for review instead of written.

## Independent review 2026-12-30 · 8dd004256a70 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 8dd004256a70
- verdict: land
- check: test_finds_updates.py
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
