---
id: "FEAT.799"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.799 — Moria's orc quarters are dressed as their words say: Durghash stronghold, prison, Burzruth, Uruk-Moragog, Black Chasm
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

## Scope

The user, 2026-12-26: "Implement next sections, start work on further orcish locations accross the map. Build the list and start" and "Check places where orc mobs are known to be, just in case." Study: indemma-knowledge readings/orc-caves-2026-12-25/moria-orcs.md (districts, order of work, hidden ways). First package: the Durghash stronghold (43 rooms), hand rows only. Moria stays dwarven under the orcs. No layout, no wall kit, no rock change here. Child of FEAT.302, sister of FEAT.776.

## Acceptance

- Each dressed room shows what its words name, and nothing the words do not name. - The throne, forge, barracks and pit are recognised at a glance in pictures after the bake.
