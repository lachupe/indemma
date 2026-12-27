---
id: "FIX.2108"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
fast_check: "zones_smoke"
deep_check: "hud_lower_right_smoke"
---

# FIX.2108 — Keep the New zone found card clear of the right-hand toolbox during slide and display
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

## Note 2026-12-27

User: "Do the buttons not clash with the notifications?" Code inspection of FEAT.832 at 5a67d108c1. ZoneNotice.advance uses viewport width less 16 at 68% height, overlapping the 24-wide column inset 8 by 16 logical pixels at rest. PopupLayer is above the buttons and stops mouse input. Check 1280x720 and 1920x1080 with a discovery card, from slide through fade, including repeated notifications, hidden toolbox and click access. Keep the four effect notices on their existing reserved edge. No live reproduction yet.
