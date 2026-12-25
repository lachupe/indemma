---
id: "FIX.1733"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "When a play queued in send_waiting cannot be sent (entry gate closed or pager/send refused), it is either held with a notice or reports the refusal rather than dropping silently."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/account_pager_smoke.gd"
deep_check: "No extra deep check beyond account_pager_smoke and account_screen_smoke"
track: "Testing track"
---

# FIX.1733 — Play queued behind a paging character list is dropped silently when sending fails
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

## Confirmed 2026-12-25

Reproduced in headless Godot: in src/runtime/hud/account_screen.gd, play_now() emits play_requested as soon as send_line() queues _waiting_line while paging and more_button.disabled. When the next MMapper.Account.Chars arrives, send_waiting() clears _waiting_line and calls sender.call(line) ignoring its bool return value, and also returns silently if answer_pager('q', true) fails. With a refusing sender, _waiting_line and _held_play are empty, nothing is sent, and notice.visible stays false.
