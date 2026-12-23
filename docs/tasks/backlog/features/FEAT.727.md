---
id: "FEAT.727"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "85c91d6479c1 2026-12-23"
implementers: ["Laptop Stabilization"]
review: {"reviewer": "fresh review subagent 2026-12-23, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "83a012ad1dc2", "verdict": "land", "check": ["test_text_check.py"], "source": "fresh read-only review on origin/main 4b883223d7, started by the building session Laptop Stabilization; named test passes there and fails without the fix", "landed": "85c91d6479c1 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FEAT.727 — One quick text check before a hand-over: lint, layers, paths, uids, tiers, facts and architecture counts in one tool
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

Turn storage/topics/stabilize-1221/quick.sh, layers.py and storage/coordinator/arch_quick.py into one tool in tools/, a few seconds, no Godot. Asked for by the coordinator 2026-12-22; it found four real faults in open branches on its first run. After the 13:00 bake.

## Independent review 2026-12-23 · 83a012ad1dc2 · independent review agent of Laptop Stabilization

- reviewer: independent review agent of Laptop Stabilization
- model: opus
- day: 2026-12-23
- sha: 83a012ad1dc2
- verdict: land
- check: test_text_check.py
- source: fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix
- recorded_by: unregistered

## Independent review 2026-12-23 · 83a012ad1dc2 · fresh review subagent 2026-12-23, wrote none of it

- reviewer: fresh review subagent 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 83a012ad1dc2
- verdict: land
- check: test_text_check.py
- source: fresh read-only review on origin/main 4b883223d7, started by the building session Laptop Stabilization; named test passes there and fails without the fix
- recorded_by: unregistered
