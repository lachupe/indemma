---
id: "FIX.2277"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["House kit partner"]
review: {"reviewer": "fa24a7e5", "model": "gemini-neon", "day": "2026-12-29", "sha": "88a4a704a21e", "verdict": "land", "check": ["test_city_crowns.py", "test_homes.py", "test_old_tower.py"], "source": "storage/topics/house-kit-proofread-1229/review-FIX.2277-88a4a704a2.md", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.2277 — Fornost and ring houses: upper windows are drawn as stone; a ramshackle barn's door may stand outside its wall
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

## Cause

House kit partner, storage/topics/house-kit-proofread-1229/findings.md. HKP-S5-1 confirmed in the data: 29 window panes in fornost_crowns.json and 8 in ring_houses.json carry material stone (tools/house_lab/city_crowns.py: stone_to turns upper glass rows into base_course). HKP-S5-2 (homes.py _ramshackle() keeps the door on one side while laid() turns the house) and S5-3 are not confirmed yet. Fornost's crowns belong to the Fornost session.

## Validation

Named checks: test_city_crowns.py, test_homes.py, test_old_tower.py

## Independent review 2026-12-29 · 88a4a704a21e · fa24a7e5

- reviewer: fa24a7e5
- model: gemini-neon
- day: 2026-12-29
- sha: 88a4a704a21e
- verdict: land
- check: test_city_crowns.py, test_homes.py, test_old_tower.py
- source: storage/topics/house-kit-proofread-1229/review-FIX.2277-88a4a704a2.md
- recorded_by: unregistered
