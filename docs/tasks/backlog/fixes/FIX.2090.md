---
id: "FIX.2090"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "effects_strip_smoke passes with its checks unchanged"}
topic_plan: "self"
fast_check: "effects_strip_smoke"
deep_check: "landing gate"
---

# FIX.2090 — effects_strip_smoke: the fullest fight row check at 1280 is red on main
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

## Found 2026-12-27

effects_strip_smoke is red on main 049c22b380 and on the joined client fixes in one check, 'at 1280 logical the fullest fight row ... is whole and inside the band'. The printed row (460, 512 wide) lies inside the band (460, 516 wide), so the width is not what fails: it is another condition of the same check (four skill cells, spell cells equal to the places, the buffer shown, the row's least width, or the line's place over the cells). Which one is not known: the check prints none of them. Skills and spells are both 254 wide. Found beside FIX.2075, whose change does not cause it.

## Validation

effects_strip_smoke
