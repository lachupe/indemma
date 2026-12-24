---
id: "FEAT.773"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Pause gives a still noon, clear sky, dry ground, no fog or Darkness, and nothing changes; pressing again runs day and weather on. A click on Time, Weather or Ground opens its list with the present one ticked and changes nothing by itself"}
worker_size: "small"
topic_plan: "self"
fast_check: "offline_world_smoke"
deep_check: "none: client HUD only"
---

# FEAT.773 — Offline world buttons: a pause and go-on button, and buttons that open their list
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

## The user's words 2026-12-25

To the buttons Noon Clear Dry under the minimap - add some small button to start / stop cycling randomly. May be reset to normal sunny day with no weather and stop randomly cycling. Press again and it goes on. Also the buttons are not quite clear. When its night the button says Night. But you click n it and it becomes day
