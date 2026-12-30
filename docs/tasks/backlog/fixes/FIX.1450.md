---
id: "FIX.1450"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A room with a plank or rush floor shows no street setts over it; streets of stone look as before"}
topic_plan: "self"
fast_check: "a reading test of floor_is_street against the floor kinds"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "0fbf84a95a7a 2026-12-30"
landed_work: "20e4c526b1bc"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "0fbf84a95a7a", "verdict": "land", "check": ["floor_pictures_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-175.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "0fbf84a95a7a 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.1450 — Street setts are painted over planks and rushes in six rooms
## Goal and scope

Request: none from the user; from the advice on FIX.1408 (ADVICE2.md), 2026-12-22.
Outcome: In a room whose floor is laid in planks or rushes the paved road's setts are not painted over that floor. Stone streets stay as they are.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: `src/runtime/world/shaders/terrain_body.gdshaderinc` (`floor_is_street()`)

## Acceptance

- The six rooms with planks or rushes show their floor without setts over it.
- Rooms with flags, setts, tiles, marble or broken paving look as before.

## Validation

- A Python reading test of the shader's question against the floor kinds, failing before the fix.
- A picture of one planks room before and after.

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

terrain_body.gdshaderinc floor_is_street leaves out two kinds of laid floor (planks, rushes). From the advice on FIX.1408 (ADVICE2.md).

## Held 2026-12-23

Held for hand-over until Shader's perf/18 branches, which rework terrain_body.gdshaderinc, have landed; then rebase.

## Independent review 2026-12-30 · 199aa461a405 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 199aa461a405
- verdict: hold
- check: floor_pictures_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec: dark band cured @ 0fbf84a95a; judged by Bugfixing on pictures of 17798 (boards) and 17795 (rushes): clean floor, no band. Review 175 under way. The baked pictures of these streets still show paving from far: next bake.

## Independent review 2026-12-30 · 0fbf84a95a7a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 0fbf84a95a7a
- verdict: land
- check: floor_pictures_smoke
- source: storage/topics/bugfixing-1224b/review-independent-175.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
