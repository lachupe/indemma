---
id: "FIX.2567"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "Tree is said only over the trunk"}
topic_plan: "self"
fast_check: "prop_tooltip_pointer_smoke"
deep_check: "map_smoke, far_ways_smoke"
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "7663be286d37", "verdict": "land", "check": ["prop_tooltip_pointer_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "handed-over"
branch: "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64"
worktree: "mume3d-bf-falls-0102"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-falls-0102", "branch": "fix/animal-falls-tree-label-0102@b93ab260c48ed094261efd224129185d2f791c64", "started": "2027-01-02T18:37:59Z"}
---

# FIX.2567 — The label under the pointer says Tree over open ground: it tests the box of the whole crown
## Goal and scope

Request: "On a screen - there is no tree" (the user, 2027-01-02, with a picture of the label "Tree" over open ground)
Outcome: The label names a tree when the pointer is on its trunk, not anywhere inside the box of its crown. Seen from above, where crowns open, only the lowest 3 m count. Things that are not drawn are not named.
Depends on: none
Constraints: Labels of everything else keep their box.

Fact and owner: none new

## Acceptance

- Open ground beside a trunk gives no "Tree" label; the trunk does.
- A hidden prop gives no label.

## Validation

Fast: prop_tooltip_pointer_smoke. Deeper: map_smoke, far_ways_smoke.

## Decisions and evidence

PropTooltip.pick() tested the screen rectangle of the whole extent, crown included, and never whether the prop is drawn. Room: Narrow Track, server id 12275429, whose words have old willows leaning over it.

## Handoff / resume

Updated: 2027-01-02, CET
Commit: 7663be286d on fix/animal-falls-tree-label-0102
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: PropTooltip.pointed_box() and the drawn check
Validation: eleven smokes green at f7949cca6b; the body smokes again after the lift; combat_smoke at 7663be286d; landing gate queued
Next action: landing gate, then landing
Blockers / unverified: none

## Independent review 2027-01-02 · f7949cca6bf4 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: f7949cca6bf4
- verdict: land
- check: prop_tooltip_pointer_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 7663be286d37 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 7663be286d37
- verdict: land
- check: prop_tooltip_pointer_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
