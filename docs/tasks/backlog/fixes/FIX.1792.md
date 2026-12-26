---
id: "FIX.1792"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"test": "way_models_walk_smoke"}
topic_plan: "self"
fast_check: "way_models_walk_smoke"
deep_check: "way_models_walk_smoke"
implementers: ["02145e90-a40a-4b1b-9bf0-f117c511578b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "claude/fix-1757-1792-fronts-0f35dd"
worktree: "fix-1757-1792-fronts-0f35dd"
assignment: {"session": "02145e90-a40a-4b1b-9bf0-f117c511578b", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1757-1792-fronts-0f35dd", "branch": "claude/fix-1757-1792-fronts-0f35dd", "started": "2026-12-26T08:47:33Z"}
---

# FIX.1792 — The bake puts a house front's window at the middle of the model's box, the game walks to its door leaf; and the porch lamp hangs at the box's middle
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The bake's window of a house front stands at the model's door leaf, where the game walks to, not at the middle of the model's box; the count of fronts over 0.3 apart (85 before) is given.
- The porch lamp hangs at the drawn door, not at the box's middle.
- The walls line of way_models_walk_smoke prints and counts its second excuse (side-stood, no leaf, drawn at the middle).

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: way_models_walk_smoke.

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

## Decisions and evidence

2026-12-26, from the review of FIX.1777 (storage/topics/bugfixing-1224b/review-independent-1776.md): bake/planes/building_fronts.py uses the box middle, BuildingFront.door_of the measured leaf (85 fronts differ by more than 0.3). No side piece stands at any of the 85 leaves today. Moving the bake's window needs keep_opening changed too: it refuses 105226 and 8020, whose model's middle is at 14 m on a side of half 8 m. attach_inhabited_porch hangs the lamp at the box middle. way_models_walk_smoke's walls line has a second, uncounted excuse (side-stood, no leaf, drawn at the middle): print it.
