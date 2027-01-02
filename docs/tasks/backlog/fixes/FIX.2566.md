---
id: "FIX.2566"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "A bashed animal falls by an animation and gets up again"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "occupant_bodies_smoke, riding_smoke"
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "7663be286d37", "verdict": "land", "check": ["combat_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "handed-over"
branch: "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64"
worktree: "mume3d-bf-falls-0102"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-falls-0102", "branch": "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64", "started": "2027-01-02T18:37:54Z"}
---

# FIX.2566 — A bashed cow, boar or wolf tips over stiffly: no fall is played although the body has one
## Goal and scope

Request: "Cows lack proper bashed animation, they just flat drop to the ground." (the user, 2027-01-02)
Outcome: A bashed animal without a knockdown or lying clip falls by its own death clip, stays down on its last frame, and gets up by the clip played backwards.
Depends on: none
Constraints: No new animation is made; a body that can lie by a clip of its own keeps its fall.

Fact and owner: none new

## Acceptance

- A bashed cow, boar or wolf plays a fall rather than turning stiffly onto its side.
- When the bash wears off it gets up.

## Validation

Fast: combat_smoke. Deeper: occupant_bodies_smoke, riding_smoke.
Visual follow-up: a picture of a bashed cow for the user.

## Decisions and evidence

With no clip for "bashed", BodyFade.topple() rolled the whole model over in 0.45 s, though these models carry a Death clip.

## Handoff / resume

Updated: 2027-01-02, CET
Commit: 7663be286d on fix/animal-falls-tree-label-0102
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the death clip as the knockdown, and its reverse as the getting up
Validation: eleven smokes green at f7949cca6b; the body smokes again after the lift; combat_smoke at 7663be286d; landing gate queued
Next action: landing gate, then landing
Blockers / unverified: The look: a picture is due to the user.

## Independent review 2027-01-02 · f7949cca6bf4 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: f7949cca6bf4
- verdict: land
- check: combat_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 7663be286d37 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 7663be286d37
- verdict: land
- check: combat_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
