---
id: "FIX.1275"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Floor of Barazinbar (72) renders cleanly without dark circular layered mesh artifact"}
topic_plan: "self"
fast_check: "Focused room/prop/shadow geometry rule test"
deep_check: "quick_gate.sh + bake + visual check"
---

# FIX.1275 — Dark circular translucent mesh artifact on the ground in Barazinbar (72)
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
- Request `5290c84fccdbee1ba825f06c63362e02` (2026-12-18T22:47:04.812Z, install `10947ad3`), rooms: Barazinbar (72)
  > whats this on the ground?

## Request picture

- `<keep>/finds/request-pictures/5290c84fccdbee1ba825f06c63362e02.webp` (Barazinbar (72))
