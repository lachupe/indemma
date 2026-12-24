---
id: "FIX.1453"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "No steps or ladder are planned into the rock at the six pairs, and 119382 has a climb on its open face"}
topic_plan: "self"
fast_check: "Python tests of the way plan"
deep_check: "whole-map way records before and after; pictures after the bake"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "37b5b2a6d373", "verdict": "land", "check": ["test_ground_ways.py"], "remaining": "way_placement_smoke, ways_ends_smoke, ways_on_ground_smoke, vertical_entrance_smoke; pictures of 119381 west, 8607 south, 112314 east after the bake", "source": "<storage>/topics/bugfixing-1223/review-1453.md; the changes checked line by line by the Bugfixing session", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "Sonnet worker of the Bugfixing session"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1453"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1453", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:31:01Z"}
---

# FIX.1453 — Six closed cave pairs keep steps or a ladder planned into the rock, and 119382's ledge has no climb on its open face
## Goal and scope

Request: Six closed cave pairs keep steps or a ladder planned into the rock, and 119382's ledge has no climb on its open face.
Outcome: A closed pair plans no steps or ladder into the rock, and a mapped climb at a ledge is drawn on its open face.
Depends on: none
Constraints: docs/contracts/bake-rules.md

Fact and owner: ground ways (bake/ways/ground_placed.py, ground_plan.py)

## Acceptance

- The way records of the closed pairs without a door (8132, 112314, 60204/60205, 8607/8608, 119381/119382) hold no steps into the rock; the pairs behind a door have their own ticket.
- A hand line that names the way's kind still wins.
- 119382 has a climb on its ledge's open face.
- The whole-map difference of the way records shows no other room changed without a reason.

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

From FIX.1355's review and advice (ADVICE2.md): pairs of the kind climb stay closed by design, but the record still plans the way into rock. 119382 is a ledge open to its cavern and wants a climb there; 14179 names a rope and gets steps (ADR 0506).

## Independent review 2026-12-24 · 37b5b2a6d373 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 37b5b2a6d373
- verdict: land
- check: test_ground_ways.py
- remaining: way_placement_smoke, ways_ends_smoke, ways_on_ground_smoke, vertical_entrance_smoke; pictures of 119381 west, 8607 south, 112314 east after the bake
- source: <storage>/topics/bugfixing-1223/review-1453.md; the changes checked line by line by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
