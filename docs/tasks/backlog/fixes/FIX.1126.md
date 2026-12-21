---
id: "FIX.1126"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
worker_size: "medium"
stage: "in-progress"
branch: "fix/1126-figure-off-stairs-1221"
worktree: "mume3d-f1126"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1126", "branch": "fix/1126-figure-off-stairs-1221", "started": "2026-12-21T20:13:50Z"}
---

# FIX.1126 — figures_ground_smoke red at 7829: a goblin behind stands in the stairwell at rest (allowed in 0.2.1)
## Goal and scope

`figures_ground_smoke` is red on main: "a goblin in 7829 (behind) stands stairwell at rest, at 112.259033203125". A mob figure placed behind the body in 7829 (High in the Dark Mountains) stands in a stairwell instead of on the room's ground, although the furthest figure off the drawn ground is 0.000 at rest. Red in the map-tier records of ca67ec5aba (v0.2.0) and 028fef2d33 (v0.2.1); allowed by the user for both releases.

Fact and owner: where figures stand (`tools/facts.py who figure`).

## Acceptance

- No figure's spot at rest falls in a stairwell or other way shape; the placement rule decides it for every room, not a fix for 7829.
- `figures_ground_smoke` green on the map tier.

## Validation

`tests/crowd_wells_smoke.gd` (fast tier, the rule on a made-up map); `tests/figures_ground_smoke.gd` with `tools/figures_ground_probe.gd` (map tier); `tools/quick_gate.sh`. Fighters' places are FIX.1323.

## Decisions and evidence

Map-tier record of 028fef2d33: logs the scratch folder indemma-gate-3546350/main-map (survey at `tools/figures_ground_probe.gd:169`). Earlier reds: `<storage>/release-train/v020-maptier-reds-1211.md`.

## Handoff / resume

Updated: 2026-12-12 Europe/Berlin
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: find the root cause
Blockers / unverified: none
