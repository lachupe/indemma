---
id: "FIX.1448"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "ff12fe9c4933 2026-12-23"
implementers: ["Laptop Stabilization"]
review: {"reviewer": "fresh review subagent 2026-12-23, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "83a012ad1dc2", "verdict": "land", "check": ["test_readings_skies.py"], "source": "fresh read-only review on origin/main 4b883223d7, started by the building session Laptop Stabilization; named test passes there and fails without the fix", "landed": "ff12fe9c4933 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1448 — tools/readings_skies.py without --dry-run drops the skies of about 200 rooms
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

## Found 2026-12-22 (Big Stabilization)

Its kept classes.json carries retired room keys, so a full run writes data/overlays/readings_skies.json without about 200 rooms' skies (found while planning FIX.1366, plans3/FIX.1366.md). Done when a run on today's readings changes nothing, or refuses and names the rooms it would drop.

## Independent review 2026-12-23 · 83a012ad1dc2 · independent review agent of Laptop Stabilization

- reviewer: independent review agent of Laptop Stabilization
- model: opus
- day: 2026-12-23
- sha: 83a012ad1dc2
- verdict: land
- check: test_readings_skies.py
- source: fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix
- recorded_by: unregistered

## Follow-up 2026-12-23

The review found that readings_skies.json cannot be written again today without --accept-drops: 41 rooms would lose a field (6 a sky field, the rest only up_a_tree). The tool names them and refuses, as asked. Settle those 41 before the next run.

## Independent review 2026-12-23 · 83a012ad1dc2 · fresh review subagent 2026-12-23, wrote none of it

- reviewer: fresh review subagent 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 83a012ad1dc2
- verdict: land
- check: test_readings_skies.py
- source: fresh read-only review on origin/main 4b883223d7, started by the building session Laptop Stabilization; named test passes there and fails without the fix
- recorded_by: unregistered
