---
id: "FIX.1276"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Down exit at On the Shore of a Lake (606) does not tear surrounding terrain"}
topic_plan: "self"
fast_check: "Focused terrain/down-exit continuity rule test"
deep_check: "quick_gate.sh + bake + visual check"
---

# FIX.1276 — Down exit tears terrain at On the Shore of a Lake (606)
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
- Request `7dd80c4008089f029b1670287a8704ee` (2026-12-18T22:50:05.066Z, install `10947ad3`), rooms: On the Shore of a Lake (606)
  > exit down is tearing the terrain. For one, this is a bug. For other, room below should likely be an instance

## Request picture

- `<keep>/finds/request-pictures/7dd80c4008089f029b1670287a8704ee.webp` (On the Shore of a Lake (606))
