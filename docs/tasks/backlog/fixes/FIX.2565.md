---
id: "FIX.2565"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "An incapacitated animal lies on the ground"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "rooster_death_smoke, occupant_bodies_smoke, riding_smoke"
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "7663be286d37", "verdict": "land", "check": ["combat_smoke", "rooster_death_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "handed-over"
branch: "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64"
worktree: "mume3d-bf-falls-0102"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-falls-0102", "branch": "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64", "started": "2027-01-02T18:37:49Z"}
---

# FIX.2565 — Dying and incapacitated animals stand on their feet: their lying pose borrows a standing clip
## Goal and scope

Request: "Bug: dying and probably incapacitated mobs still stand on their feed on the screen." (the user, 2027-01-02, after a play session on arch)
Outcome: An animal MUME calls incapacitated, mortally wounded or stunned lies on the ground. A body without a lying clip no longer borrows a standing one for it; it falls by its own death clip and lies on its last frame, and a body without any death clip tips over as before.
Depends on: none
Constraints: MUME's position word decides who is down; a fighting animal in bad health keeps standing.

Fact and owner: none new

## Acceptance

- A wolf, boar or cow set to incapacitated goes down and lies still; standing again, it gets up.
- A body with a real lying clip looks as before; a silhouette without clips still tips over.

## Validation

Fast: combat_smoke. Deeper: rooster_death_smoke, occupant_bodies_smoke, riding_smoke.
Visual follow-up: a picture of a downed animal for the user.

## Decisions and evidence

The pose "down" fell back through sleep and rest to "sit", which these models answer with a standing clip (Idle_2_HeadLow, Idle_Headlow), so BodyFade.can_lie() said yes and the figure never fell. Session log of 2027-01-02: a boar at 11:18:26, wolves at 11:16:53, 11:22:12 and 11:22:46. In the reported picture the bull was "Awful" but MUME still had it fighting.

## Handoff / resume

Updated: 2027-01-02, CET
Commit: 7663be286d on fix/animal-falls-tree-label-0102
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: fall_clip, mid_fall() and the lying rule in bind_clips()
Validation: eleven smokes green at f7949cca6b; the body smokes again after the lift; combat_smoke at 7663be286d; landing gate queued
Next action: landing gate, then landing
Blockers / unverified: A reaction queued while it dies can play once more (review B5, low).

## Independent review 2027-01-02 · f7949cca6bf4 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: f7949cca6bf4
- verdict: land
- check: combat_smoke, rooster_death_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 7663be286d37 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 7663be286d37
- verdict: land
- check: combat_smoke, rooster_death_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
