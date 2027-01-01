---
id: "FIX.2442"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "wave4_dialogs_smoke covers a refreshed tab left before its reply, a second empty tab clicked before the first reply, and a typed view after a refused request"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "menu_smoke"
requests: ["FEAT.918"]
track: "UX & UI"
implementers: ["P1 Bug Triage"]
review: {"reviewer": "indemma-reviewer fa0efccb", "model": "Gemini Neon", "day": "2027-01-01", "sha": "21f216b7591d", "verdict": "land", "check": ["wave4_dialogs_smoke"], "source": "<storage>/topics/fix2442-0101/review-2442.md", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.2442 — War window: a late reply pulls the window back to a tab the player left, and a second empty tab never asks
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

## Findings

From the independent review of FEAT.918 at 210c01f3f9, read from the code, not reproduced. 1: refresh a War tab that has a page, click another tab before the reply: the reply pulls the window back (global_reader_window.gd:322, text_dialogs.gd:215-235). 2: click a second empty tab before the first reply: refused with a flash, never asked again by itself (global_reader_window.gd:328, text_dialogs.gd:829). 3: the mark for a tab the player left can outlive its request, so one later typed view of that topic is stored but not shown. Also: a short error reply is kept as the tab's page; one empty army, a longer dark list, paged and coloured replies have no test.

## Independent review 2027-01-01 · 21f216b7591d · indemma-reviewer fa0efccb

- reviewer: indemma-reviewer fa0efccb
- model: Gemini Neon
- day: 2027-01-01
- sha: 21f216b7591d
- verdict: land
- check: wave4_dialogs_smoke
- source: <storage>/topics/fix2442-0101/review-2442.md
- recorded_by: unregistered
