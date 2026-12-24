---
id: "FIX.1183"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "clock_through holds with every slot busy"}
topic_plan: "self"
fast_check: "shader_warmup_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "b25f4462c689 2026-12-24"
landed_work: "b25f4462c689"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Opus worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["shader_warmup_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "b25f4462c689 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1183 — shader_warmup_smoke clock_through: through() turned true while every worker was in one long run (gate red, intermittent)
## Goal and scope

Request: the coordinator's finding, 2026-12-16: package nobake1216e's resume gate went red on
`shader_warmup_smoke` check "while every worker is in one long run, through() is false"
(`tests/shader_warmup_smoke.gd` clock_through, line 203). The same test passed in the package's first attempt
(141 s) on the same code; no branch of the package changes clock_through or `src/runtime/render/worker_clock.gd`.
The failing run took 181 s while every Godot slot was busy (watchdog_smoke waited 159 s for a slot).
Outcome: find why WorkerClock.through() reads a worker as broken off while a task holds it in an 800 ms busy loop
(load on the machine, tasks not yet started by the pool one frame after add_task, schedstat runnable time under
contention, or the look spacing) and change the source so the rule holds under load. Not a retry, a longer window
or a looser check.
Depends on: none
Constraints: FIX.821 (through()), FIX.573 (the one compiled rule), ADR 0242.

Fact and owner: WorkerClock in src/runtime/render/worker_clock.gd (`tools/facts.py who worker_clock`).

## Acceptance

- clock_through's checks hold on a loaded machine (the gate with every slot busy) as well as idle.
- The compiled()/through() rule ShaderWarmup and LandBake read is unchanged in meaning.

## Validation

shader_warmup_smoke, run under load (several gates in parallel) and idle.

## Decisions and evidence

- Red log: `<storage>/packages/nobake1216e/land.log` (gate `<storage>/tmp/indemma-gate-1889913/tests/shader_warmup_smoke.log`).
- Green on the same code: `<storage>/packages/nobake1216e/land.attempt-1.log` line 33.

## Handoff / resume

Updated: 2026-12-16 Europe
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose the false through() under load
Blockers / unverified: whether it also reds on main under load is unverified

## Independent review 2026-12-23 · a89bd6cd3124 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: a89bd6cd3124
- verdict: land
- check: shader_warmup_smoke
- source: <storage>/topics/bugfixing-1223/review-tasks2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: shader_warmup_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
