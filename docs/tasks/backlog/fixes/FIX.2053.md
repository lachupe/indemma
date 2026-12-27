---
id: "FIX.2053"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "whole-map prop list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the matching or counting"
deep_check: "landing gate"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/prop-readings-1227"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/prop-readings-1227", "started": "2026-12-27T13:54:05Z"}
---

# FIX.2053 — Counts add up two mentions of one thing, and count things the words say are gone
## Goal and scope

Request: found while fixing FIX.1919, 2026-12-27; filed by Bugfixing laptop.
Outcome: two mentions of one thing count once, and things the words say are gone are neither counted nor drawn.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 37518 draws no standing statues for 'niches with pulled-down statues'.
- 34339, 116656 and 795 count their one thing once.
- The 17 merged numbers that name two real things keep their sum.
- Every room whose count changes is listed over the whole map, gains and losses named separately.
- A rule test is red before and green after.
- Rooms whose readings are unchanged and correct keep their props.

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

2026-12-27, from FIX.1919. 37518 counts 24 statues from 'niches with pulled-down statues': once FIX.1919 lands 12 would stand where the words say they are gone. bake/props/amounts.py merge_count adds two mentions of one thing: 34339 statue 3, 116656 bench 2, 795 statue 2. Of 20 merged numbers 17 name two real things, so the rule must tell the cases apart by the words. Related: FIX.1902 (denied torches).
