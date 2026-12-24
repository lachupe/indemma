---
id: "FIX.1658"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-24"
superseded_by: "FEAT.765"
---

# FIX.1658 — Prop editor: after a restart, editing a room's props drops the list of earlier sessions; a move undone after a save stays in the export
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

## Found 2026-12-24 (reviews of FIX.1433)

Two older faults of the prop editor, neither made by FIX.1433. (1) After a restart the editor begins a room's hand/remove list anew: the first edit writes a list without the props of earlier sessions. (2) A move taken back with undo after a save stays in overlay.json and in the export, since the file only grows; the hand layer keeps it and nobody is told. Evidence: storage/topics/bugfixing-1223/b6-1433-findings.md and the review of FIX.1433, finding 4. Wanted: what the editor shows after a restart and what it saves are the same; an undone change leaves the export. Waits for FIX.1433 to land. The user ranks editor convenience low; this is lost work, not convenience.

## Note 2026-12-24

The user, 2026-12-24, on retiring the prop editor: "Retire, remove all of its testa". Closed without landing; FEAT.765 removes the editor.

## Superseded 2026-12-24 by FEAT.765

The prop editor is retired on the user's word, 2026-12-24
