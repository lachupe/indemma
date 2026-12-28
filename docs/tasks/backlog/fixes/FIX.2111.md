---
id: "FIX.2111"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "both smokes green on main"}
topic_plan: "self"
fast_check: "tests/room_moves_smoke.gd"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["room_moves_smoke"], "remaining": "found_equivalence_smoke still over its time limit", "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-2111", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77"
worktree: "bugfix-lead-1227"
stage_note: "reviewed and gated on the joint branch of eight fixes; no bake; found_equivalence_smoke stays open"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77", "started": "2026-12-28T00:39:36Z"}
---

# FIX.2111 — room_moves_smoke red and found_equivalence_smoke over its time on main after the second bake
## Goal and scope

Request: seen by the session Bugfixing on plain main e741f3eda2 (storage/rented/results/probe-bf-main-reds-1227-1227-192240-1600568).
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- room_moves_smoke is green on main: "The west end's way east out of its miniature is wide" and "Through the eyes rooms are built 5 rooms out" hold, or the test says why the expected value changed.
- found_equivalence_smoke ends within its time limit on the rented machine, or the test runner gives it the time it needs; what made it slower is named.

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

## Independent review 2026-12-28 · 4dc091e529c6 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 4dc091e529c6
- verdict: land
- check: room_moves_smoke
- remaining: found_equivalence_smoke still over its time limit; the smoke has not run yet
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: room_moves_smoke
- remaining: found_equivalence_smoke still over its time limit
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
