---
id: "FEAT.667"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Global reader spans viewport height with sane top/bottom margins and auto-loads default entry on open"}
topic_plan: "self"
fast_check: "Focused GDScript HUD/news reader smoke test"
deep_check: "quick_gate.sh + visual check"
---

# FEAT.667 — Global reader full vertical height with margins and auto-load default option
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

## Player request
- Request `5ed7e355e9b587c0220cab2af31089e7` (2026-12-18T21:38:20.756Z, install `2d367134`), rooms: Old East Road (117088)
  > GLobal reader shall take full screens vertical space, except for some sane margin up and down. It should also load the default option automatically - recent news, or unread news or help file entry etc etc

## Request picture

- `<keep>/finds/request-pictures/5ed7e355e9b587c0220cab2af31089e7.webp` (Old East Road (117088))
