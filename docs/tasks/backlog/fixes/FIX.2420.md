---
id: "FIX.2420"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2420 — Late or repeated answers after an unclear command are shown in the wrong place or twice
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

## Findings of the second review of FEAT.719 (4d902897ce)

None of these blocks FEAT.719; all are rare. Builds on feat/719-command-marks-1230. 1. trade_state.gd on_lines() emits operation_changed also when the outcome did not change: with the shop window closed, more words on an unclear mend or purchase say "No clear answer" again and ask for the carried list again. Emit only at a changed outcome. 2. examine_popup.gd settle_consider(): after a Consider that ended without a verdict, a typed consider of another figure would be shown in the open dialog. 3. loot_dialog.gd close() keeps _doubted: a late answer can land on the receipt of a list opened again within about 5 s. 4. trade_state.gd correct(): a Retire refused at its second step reads "1 of 2 went; stopped" and not a red cross with MUME's words.
