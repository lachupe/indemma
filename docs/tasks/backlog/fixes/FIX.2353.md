---
id: "FIX.2353"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2353 — News/Viewed quick actions: add Warlords (view warlords) and Explorers (view explorers)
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

## Review

indemma-reviewer f4ff6a37 LAND at bf2568aaf07f60888f412ec7f9509194d98fbf67; gate PASSED (4/4 Godot smokes incl. wave4_dialogs_smoke, 11/11 Python, gdlint 0, gate record on arch).

## Validation

tests/wave4_dialogs_smoke.gd verifies Warlords and Explorers buttons exist in GlobalReaderWindow.viewed_row and emit 'view warlords' and 'view explorers'.

## Acceptance

- Warlords button appears in News -> Viewed & Maps and sends 'view warlords'. - Explorers button appears in News -> Viewed & Maps and sends 'view explorers'.
