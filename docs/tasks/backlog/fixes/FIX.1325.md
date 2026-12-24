---
id: "FIX.1325"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "5110 has an arm east that a figure stands on"}
topic_plan: "self"
fast_check: "deck_one_owner_smoke"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "fresh reviewer of the ramp's speed", "model": "opus", "day": "2026-12-24", "sha": "35e54070dd21", "verdict": "land", "check": ["under_bridge_smoke", "bridge_arch_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1325-c.md; rooms finished at once are a ticket of their own, FIX.1636", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "Opus worker of the Bugfixing session", "worker FIX.1325"]
stage: "handed-over"
branch: "fix/1325-ramp-of-the-bridge-1224@35e54070dd219936faec95a29aa8cdb2dbda1242"
worktree: "mume3d-bf-tasks"
stage_note: "Landing gate green 2026-12-24 on the rented machine, reviewed, look accepted by the user, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1325-ramp-of-the-bridge-1224@35e54070dd219936faec95a29aa8cdb2dbda1242", "started": "2026-12-24T10:57:21Z"}
---

# FIX.1325 — Bridge deck 5110 (arched model) has no arm to its exit east: DrawnGround.deck_lift only knows the position along the span
## Goal and scope

Request: none from the user; split from FIX.752, evidence below.
Outcome: The way out east of the bridge at 5110 has its deck arm, and a figure walks on it, not over it. Straight decks do not change.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: bridge.deck_arms, src/runtime/rooms/deck_arms.gd:ways_of

## Acceptance

- 5110 has an arm to its exit east that meets the arched deck without a step.
- A figure on the arm stands on it (0.05).
- Decks without an arch keep their arms and lifts.

## Validation

- `deck_one_owner_smoke` or a new case on an arched deck with a side way.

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

## Evidence 2026-12-21

Split from FIX.752 because drawn_ground.gd is held by house kit branches. The crown is about 1.77 above the ends, so a figure would float over a sloping arm. Found by the stabilization batch of 2026-12-21; evidence and the adviser's reading in <storage>/topics/stabilize-1221/plans/FIX.752.md.

## Independent review 2026-12-23 · a89bd6cd3124 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: a89bd6cd3124
- verdict: land
- check: bridge_arch_smoke
- source: <storage>/topics/bugfixing-1223/review-tasks2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

The user, 2026-12-24, on the before/after pictures: "On the screenshots the bridges have different material. Also there is this cobblestone ground terrain below the bridge, which is unnecessary in indoor instances, unless specified other way around (by descs for example)". So: not landed as is; the arm takes the bridge's own material.

## Note 2026-12-24

2026-12-24: reworked at fix/1325-ramp-of-the-bridge-1224 @ d666919b39100f446b3be21da9ce6e72b69aeb8f (the ramp is half of the bridge's own model); review LAND (review-1325.md), rented gate PASSED 108 s. HELD by the lead: BridgeModel.make() takes about 180 ms on the main thread at every build of 5110 with the ramp (0.1 ms without; rented machine, probe/1325-cost-1224). To be cured before it lands. The user's look is asked.

## Independent review 2026-12-24 · 35e54070dd21 · fresh reviewer of the ramp's speed

- reviewer: fresh reviewer of the ramp's speed
- model: opus
- day: 2026-12-24
- sha: 35e54070dd21
- verdict: land
- check: under_bridge_smoke, bridge_arch_smoke
- remaining: rooms finished at once: FIX.1636
- source: <storage>/topics/bugfixing-1223/review-1325-c.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 35e54070dd21 · fresh reviewer of the ramp's speed

- reviewer: fresh reviewer of the ramp's speed
- model: opus
- day: 2026-12-24
- sha: 35e54070dd21
- verdict: land
- check: under_bridge_smoke, bridge_arch_smoke
- source: <storage>/topics/bugfixing-1223/review-1325-c.md; rooms finished at once are a ticket of their own, FIX.1636
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

The user, 2026-12-24, on the pictures of 5110: "This new ramp is perfect. Land." and "land for sure"; also: "We need the same in some other places, i think. Moria?"
