---
id: "FEAT.764"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.764 — Village icon: replace the procedural village symbol with something better (seen at 12112, the hidden village)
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

## The user's ask 2026-12-24 (for the House kit track)

The user, 2026-12-24, shown <storage>/verify-queue/plan-1224/MAPEDIT.1116/12112-play-south.png (MAPEDIT.1116, room 12112's south way) and asked whether it reads as a village: "Yes, but send this to house kit to replace with something better. For now, close the ticket". The symbol is TownModel.village (src/runtime/rooms/town_model.gd: houses round a green inside a hedge), drawn for the village family of spaces. From play height it looks like one cross-roofed house in a hedge ring. Replace it with a better village icon from the house kit. Related: MAPEDIT.1116 (closed), FEAT.200 (settlements as icons), FEAT.177 (a village instance's way in). Capture rooms: 12112
