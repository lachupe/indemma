---
id: "FIX.2087"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2087 — A backstabbed orc that fights back leaves its place and turns: skill_acts_smoke is red on main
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

## Request and evidence 2026-12-27

Found while joining the client fixes of 2026-12-27; nobody had a ticket for it. Seen: skill_acts_smoke fails three checks of fought_checks() (tests/skill_acts_smoke.gd:288 on): after a backstab MUME says the orc fights the player; the orc should keep its place with its back still turned, and face the player once the player is home. It moves at once, its back is not turned, and it does not face the player afterwards (1.00). Same three checks fail on plain main: <storage>/rented/results/main-1227-094025-3715830 on arch, and on every branch run today (feat/butcher-clock-1227, integration/client-fixes-1227 @ d4bf8d6f61). Cause not looked for. Last commits to src/runtime/world/room_occupants_fight.gd on main are of 2026-12-25 and 26 (battle lines, 0ca403c336 'People stand on the measured floor'). Acceptance: the three checks pass because the orc stands as described, with the checks unchanged; combat_smoke stays green. ## Validation - skill_acts_smoke, combat_smoke
