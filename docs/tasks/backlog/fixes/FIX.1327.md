---
id: "FIX.1327"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From inside each house whose model draws the way, a shut door shows one leaf and blocks, an open door shows the same leaf swung and lets the body pass, and both sides agree after crossing and returning"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "house_entry_probe.gd --entry=11214:east reports one owner, one leaf and equal hits on both faces, open and shut"
deep_check: "Sample every same-frame model-drawn way with a door on main (84 rows): exactly one owner per face; two-frame portals (9e386b9f3c) and way_object doors unchanged"
---

# FIX.1327 — A house's own door is neither drawn nor blocking from inside (84 ways, Tharbad sentry first)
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
