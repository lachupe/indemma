---
id: "BAKE.240"
kind: "bake"
status: "needs-verification"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
landed: "2d412c348099 2027-01-02"
review: {"reviewer": "fresh-reviewer-1230", "model": "Claude Opus", "day": "2026-12-30", "sha": "a4b0bfa30a", "verdict": "land", "check": ["test_side_idle.py"], "measured": "idle step 7s 163-213 s of user CPU before, 71-78 s after", "source": "<storage>/bake-improve-1230/review/VERDICT-2.md", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494", "landed": "2d412c348099 2027-01-02"}
stage: "live"
stage_note: "Missing to close: a review of what landed (399 commit(s) with changes after the judged a4b0bfa30a)"
---

# BAKE.240 — Side pieces (7s): with every piece read back the step still works 140 s on one core
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Scope 2026-12-30

Request: the user, 2026-12-30: 'Pick up stats, how long do the bakes take? Even the smallest changes' and 'BAKE IS EXPENSIVE. TRY TO SAVE TIME AND NOT REBAKE'. Measured, <storage>/bake-logs/20261230-040339-world/step7s.log: side_first 0 computed, 13636 from the store, side_laid 0 computed, 66 from the store, every other kind read back, and still user 140.7 s, 160 s of wall on about one core. Acceptance: (1) the record names where those seconds go, by function; (2) a run in which no piece is dirty does no whole-map work it can prove unneeded; (3) a run with few dirty pieces costs in proportion to them; (4) the written files are equal byte for byte, shown on a made-up map and by the next normal bake; (5) the step prints its laps, so the next bake shows the gain. Keys never become narrower than what was read (docs/contracts/bake-rules.md).

## Note 2026-12-30

2026-12-30: done on perf/bake-240-1230 @ 709532bf11, merged on land/bake-join-1230. Idle run 163-213 s of user CPU before, 71-78 s after; output, read record and code files equal. No gate, second review or bake yet.

## Independent review 2026-12-30 · a4b0bfa30a · fresh-reviewer-1230

- reviewer: fresh-reviewer-1230
- model: Claude Opus
- day: 2026-12-30
- sha: a4b0bfa30a
- verdict: land
- check: test_side_idle.py
- measured: idle step 7s 163-213 s of user CPU before, 71-78 s after
- source: <storage>/bake-improve-1230/review/VERDICT-2.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494
