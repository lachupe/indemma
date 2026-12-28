---
id: "FIX.2024"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "eae08d428df1 2026-12-28"
landed_work: "d67747a9cbe6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "eae08d428df1", "verdict": "land", "check": ["test_cave_shell_ways.py"], "remaining": "after the bake: stairs_smoke green on 107215 and 108615; one large move seen (115137 or 122718)", "source": "storage/topics/bugfixing-1224b/review-independent-71.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "eae08d428df1 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake: stairs_smoke green on 107215 and 108615; one large move seen (115137 or 122718); a review of what landed (22 commit(s) with changes after the judged eae08d428df1) \u00b7 planned: scenario \u00b7 the acceptance lines hold in a test and at the named rooms"
---

# FIX.2024 — stairs_smoke is red on main: people stand on the stairs up in two tunnels (107215 Rough Tunnel, 108615 Underground Ravine)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Nobody stands on the stairs in 107215 and 108615; stairs_smoke is green.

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

## Finding

Measured on main c7a5ea6b09 on 2026-12-27: storage/rented/results/probe-main-1747-compare-1227-1227-082841-2036792. Find when it began and cure the rule, not the named rooms.

## Independent review 2026-12-27 · eae08d428df1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: eae08d428df1
- verdict: land
- check: test_cave_shell_ways.py
- remaining: after the bake: stairs_smoke green on 107215 and 108615; one large move seen (115137 or 122718)
- source: storage/topics/bugfixing-1224b/review-independent-71.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

The cave shell's import of bake.ways.room_slots is declared in bake/folders.json; review 74 approves that growth under bake-rules 5.2 (review-independent-74.md).

## Decisions and evidence

- 2026-12-28 on baked main 6bd69ee953: stairs_smoke green (storage/rented/results/probe-look-nb4-1228-1228-094326-490157).

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds. 115137 and 122718: the figure stands clear of the stairs (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/2024_*.png); stairs_smoke green.
