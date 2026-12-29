---
id: "FIX.1826"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "whole-map count before and after, red test first", "visual": "the capture rooms look right"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1826 — Rock still fills the opening of a hidden cave mouth after it is found
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Once the hidden way is found, nothing stands in the drawn opening or on the walk through it; the barrier beside it stays.
- Before it is found nothing changes: no gap, no thinner barrier (ADR 0504).

Capture rooms: 5706 5705 110050 110597 6773 8498 8544 8565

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

## Found 2026-12-26 (FIX.1770)

FIX.1770's rule (bake/side_pieces/mouth_opening.py) leaves hidden mouths out on purpose. Rock then still stands in the opening after the way is found: 5706 W (seen from 5705 E, 6 of 24 pieces), 6326 N at 110050 S (3 of 38), 110553 E at 110597 W (1 of 8), 6777 W at 6773 S, 8565 S at 8498 W and at 8544 W / 8565 E. Counted over the 33 sides the first cure touched, not over all sides: count the whole map first (also 116879 S and 116934 E).
Findings: storage/topics/bugfixing-1224b/1770-findings.md.

## Decisions and evidence

Parked by Bugfixing, 26 Dec: 9 of 115 secret mouths, 36 pieces (106433 W, 110553 E, 115385 S, 20712 E, 5706 W, 6326 N, 6777 W, 8565 S, 880 S). The cure needs a new format of the side pieces (schema 4 to 5) and a side bake; do it with the next change of that format. Design: storage/topics/bugfixing-1224b/1826-findings.md, the full variant with moved copies, unfound drawing row for row as today.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 9 of 115 secret mouths, 36 pieces.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
