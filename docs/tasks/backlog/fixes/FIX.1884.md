---
id: "FIX.1884"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1884 — Six Moria caves lie so close under a hall floor that a player troll's head is in the roof (37786, 38151, 38154, 38186, 38187, 38188)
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

## Findings from FIX.1769

Found 2026-12-26 by the laptop session on FIX.1769. The floor of these caves stands at 2.3, the floor of the hall over them at 4.6; 0.3 goes to that floor, which leaves a roof of 2.0 (38186 over 88% of its cell). A player troll is 2.30 high: head 0.30 into the rock, first-person eye at 2.10, 0.10 over the roof. Man 1.7, elf 1.8 and numenorean 1.85 fit. No walk rule needs headroom and third person cuts the roof; not looked at in the game. The space was as tight before FIX.1769 (the roof stood at 6.6 and was cut away inside the hall). Possible cure: the step that sets these cave floors leaves them 0.35 lower (1.95 or less); that changes heights the user sees, so ask first. Numbers: laptop storage/bugfix-1226/1769-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Six Moria caves too low for a troll.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
