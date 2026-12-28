---
id: "FEAT.859"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A replay distinguishes observed rooms, fights, spells and coin changes from missing evidence."}
topic_plan: "FEAT.852"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
---

# FEAT.859 — Explore mapped adventures, combat efficiency and spell uptime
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

## Player statistics track

Later feasibility work. Explore routes, kill and death locations, XP by area and group, combat duration, XP per fighting minute, spell coverage and money gained or spent. Show unknowns for missing evidence. Keep location history local. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”
