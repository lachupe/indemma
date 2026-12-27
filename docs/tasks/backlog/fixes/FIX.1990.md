---
id: "FIX.1990"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Check both directions at 114373. Move the walking point south toward the direct line while keeping it on walkable ground. Also check Rivendell and Moria north\u2013south stretches by entering from opposite ends. Prefer compact rooms with connector roads. Retained long rooms should converge on the same safe standing area along their long axis. Preserve separate door crossings and avoid forcing everyone to the geometric centre."}
topic_plan: "self"
requests: ["ffba2092f042eb607751c985b801a8b6"]
---

# FIX.1990 — Shared arrivals in long rooms and a direct crossing in Rivendell courtyard 114373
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

## Covers rooms: The Courtyard (114373) · ffba2092f042eb607751c985b801a8b6 > center of this room should be more south. Player should not go like A letter when traversing from west to east <keep>/finds/request-pictures/ffba2092f042eb607751c985b801a8b6.webp ## Acceptance Check both directions at 114373. Move the walking point south toward the direct line while keeping it on walkable ground. Also check Rivendell and Moria north–south stretches by entering from opposite ends. Prefer compact rooms with connector roads. Retained long rooms should converge on the same safe standing area along their long axis. Preserve separate door crossings and avoid forcing everyone to the geometric centre. User in chat, 27 December 2026 > I am not a fan of huge long rooms. Not in moria, not in rivendell. > They are confusing. It is better to use this connector roads. > Well, we can keep them, but then the person entering from south and from the north should still land in about the same spot. If the room is stretched N to S.
