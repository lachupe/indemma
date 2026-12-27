---
id: "FIX.1995"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 7998 and 8036 see one curved off-white span with bare edges. Walk it both ways and check both landings and clearance above water."}
topic_plan: "self"
requests: ["FEAT.633"]
---

# FIX.1995 — Rivendell’s Bruinen crossing 8035 loses its pale stone and single arch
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

## Request link 2026-12-27

User, 27 December 2026: “The bridge is also missing? Current one is plain stone bridge. I thought we rendered some new bridges.” Working identification from the description. On main 7f21d64c93 and prep 6ac39195ab, 8035 has bridge:marble in readings but stone_bare wins in PropLooks.catalogue_look. The placeholder is grey and the local height data gives no deck arch. Restore the off-white single span without rail or kerb. Keep the carved bridge at 105228, the covered bridge at 111186 and the miniature distinct. Compare from the bank and river. Audit at <storage>/topics/feat-633/intake-1227/bridges.md.
