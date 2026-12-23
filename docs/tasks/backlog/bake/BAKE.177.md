---
id: "BAKE.177"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.177 — storey_rule.py keeps its own meeting limit of 1e-6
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

## Cause and acceptance

Cause: bake/layout_py/storey_rule.py TOUCH = 1e-6 is a second owner of the limit by which rooms meet; the other code takes the shared MEET_WITHIN (0.001 cell). The layout leaves gaps up to 0.000992 cell by mixed rounding (7625|7626 and 7626|7627 'Base of a Cliff', 1.6 cm; 1697 with 0.33333; 120170 size 0.66625), just under the limit, and nothing guards the next one from passing it. Left alone on the meet branch because a change there can move storeys in the layout (six thin overlaps join rooms of two authored storeys). Acceptance: one owner of the limit (storey_rule reads it, or the choice is written in the fact row); a check on the layout fails when any gap passes 0.0009 cell or the layout rounds so that none exceeds it; storeys unchanged on the kept layout, shown by comparing. Source: checks/morning/MEET.md, REVIEW-MEET.md (lines 57, 65).
