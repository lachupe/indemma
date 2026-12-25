---
id: "FEAT.786"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "action_bar_smoke, test_default_bindings: F1-F12 bind #slot 1..12, Slot 1 defaults to kill $target, Slots 5-8 default to open/close/unlock/lock $door"}
worker_size: "medium"
fast_check: "tests/action_bar_smoke.gd"
deep_check: "tests/fight_keys_smoke.gd"
---

# FEAT.786 — Default slots on F1-F12: Kill in Slot 1, doors in Slots 5-8, class starters in Slots 2-4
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

## User decision 2026-12-25

User (2026-12-25) chose Option 3: F1-F12 all mapped to #slot 1..12, with Kill (kill $target) in Slot 1, doors (open/close/unlock/lock $door) in Slots 5-8, and class starters in Slots 2-4 ("3, not sure how on mac"). Revises ADR 0483 / ADR 0556 (new ADR to be added with the implementation). On macOS, F-keys work with Fn or standard-F-keys enabled, and plain 1-9 remain unbound for easy rebinding.
