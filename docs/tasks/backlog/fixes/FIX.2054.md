---
id: "FIX.2054"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "whole-map list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer subagent", "model": "opus", "day": "2026-12-27", "sha": "74de00c6d9f2", "verdict": "land", "check": ["set_numbers_smoke"], "source": "<storage>/bugfix-1226/2054-review.md", "topic": {}, "recorded_by": "5e341e68-4e1d-42c8-b985-b59ab043149b"}
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop", "Bugfixing laptop side session"]
stage: "handed-over"
branch: "fix/bugfixing-laptop-1227m@af2a636d891c92bc09446cead9d1c3e6e34c032b"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bugfixing-laptop-1227m@af2a636d891c92bc09446cead9d1c3e6e34c032b", "started": "2026-12-27T21:43:38Z"}
---

# FIX.2054 — Thirty sets of columns, torches and statues stand fewer than the number the words state
## Goal and scope

Request: found while fixing FIX.1919, 2026-12-27; filed by Bugfixing laptop.
Outcome: a set of columns, torches or statues is laid out for the number the room's words state, in its own arrangement.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 37818 (20 columns), 105082 (17), 101339 (12) and 111187 (12) stand with their stated number, or the most that fits clear of the ways, named with the reason.
- The set keeps one style and one pattern, clear of ways, doors and other furniture; nothing else in the room is lost.
- Every set that changes is counted over the whole map, gains and losses named separately.
- A rule test is red before and green after, and before/after pictures of 37818 and 101339.
- Rooms the cause does not touch stay as they are.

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

2026-12-27, from FIX.1919. The arranger lays out a fixed pattern and ignores a larger stated number: 37818 6 of 20 columns, 105082 10 of 17, 101339 8 of 12, 111187 6 of 12. Loose further pieces beside the set were tried and look wrong (two styles of columns in 37818, storage/bugfix-1226/1919-pictures/sheet.png). Wanted: the set itself is laid out for the number, in rows, clear of the ways.

## Independent review 2026-12-27 · 74de00c6d9f2 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: opus
- day: 2026-12-27
- sha: 74de00c6d9f2
- verdict: land
- check: set_numbers_smoke
- source: <storage>/bugfix-1226/2054-review.md
- recorded_by: 5e341e68-4e1d-42c8-b985-b59ab043149b

## Note 2026-12-27

Built on fix/set-numbers-1227 @ 74de00c6d9. Short of their words, the most that fits: 101339 11 of 12 (the twelfth place is on the stair), 111187 6 of 12 (two walls, one with the way), 2085 4 of 5, 12916 7 of 8, 1807 and 102655 3 of 4, 2300 5 of 6, 37518 12 of 24 (capped at 12), 13328 6 of 20.
