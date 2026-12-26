---
id: "FIX.1888"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "startup_monitor_smoke, startup_in_game_smoke, loading_panel_let_in_hidden_smoke, scripts_compile_smoke"}
worker_size: "small"
topic_plan: "self"
fast_check: "startup_monitor_smoke"
deep_check: "rented.sh gate"
requests: ["FEAT.796"]
---

# FIX.1888 — Start-up bar and details: drop time-left estimates and unify step list in execution order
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

## Validation

tests/scripts_compile_smoke.gd, tests/startup_monitor_smoke.gd, tests/startup_in_game_smoke.gd, tests/loading_panel_let_in_hidden_smoke.gd, rented.sh gate

## User words 2026-12-26

Mmm, I do not really like the "time left" in details and small bar, when loading. It does not work well, so better remove it. In details dialog, the parts "you can move" and "you cannot move", do they work? Better put them all together, because, see the screenshot - opening view takes the last step?
