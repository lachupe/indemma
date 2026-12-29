---
id: "FIX.1915"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a painted shut door at a hidden way only on a house without any other door, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1915 — Three houses with an open door also show a painted shut door at their hidden way (2477 west, 2479 west, 3175 west)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A house shows a painted shut door at its hidden way only when it has no other door at all (ADR 0504); 2477 west, 2479 west and 3175 west show plain wall.
- Counted over all such faces, before and after; the 29 right ones keep their door.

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

## Decisions and evidence

From the review of FIX.1893 (review-independent-1893.md, point 4). ADR 0504: only a house with ONLY hidden doors shows a painted shut door. 2477:west|2482:east and 2479:west|2480:east have the open door 2479:south|17722:north; 3175:west|3177:east has 3176:west|17823:east. The bake chooses the leaf cover without asking for another door of the house. 29 of 32 such faces are right. Needs a bake.

## Finding 2026-12-27: no fault

The three faces (2477 W, 2479 W, 3175 W) lead into buildings whose only doors are hidden (2482; 2480 and 2481; 3177), so the painted shut door is right by ADR 0504. The open doors named in the report belong to other buildings (17722, 17823). No code change. Closing waits for the user's word. Source: storage/topics/bugfixing-1224b/1915-findings.md.

## Review 2026-12-27

The independent reviewer agrees: no fault, inn and stables are two houses. Source: storage/topics/bugfixing-1224b/review-independent-43.md.

## Question for the user

- Close as no fault?

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: nothing named. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
