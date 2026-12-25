---
id: "FIX.1732"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "GroupCalls banner and line wrap and clamp within hud.bottom_span above the bottom bars, covering neither the Log nor the lower-right corner at 1280x720 and 1600x900."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/bottom_bars_smoke.gd"
deep_check: "Layout check at 1280x720 and 1600x900; no extra deep check beyond bottom_bars_smoke"
track: "Testing track"
---

# FIX.1732 — Group calls banner and line centre on the whole screen and can overlap the Log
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

Confirmed in src/runtime/hud/group_calls.gd refresh_shown() and headless Godot: shown.position.x = (screen.x - wanted.x) * 0.5 with no autowrap and no clamping to hud.bottom_span (unlike ActionNotice after FIX.1721). At 1422x800 bottom_span=(509.7, 1089.16) and log=[0..497.7, 584..800]; shown.y=728 sits inside the Log's vertical band, so a 56-char banner reaches x=510.0 and any wider banner or narrower screen (1280x720) overlaps the Log.
