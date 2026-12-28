---
id: "FIX.2127"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "door_leaf_kits_smoke green"}
topic_plan: "self"
fast_check: "door_leaf_kits_smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/bugfixing-ten-all-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-all-1228", "started": "2026-12-28T02:04:07Z"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1aed817697ef", "verdict": "land", "check": ["door_leaf_kits_smoke"], "source": "storage/bugfixing-ten-1227/review-2127.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
---

# FIX.2127 — door_leaf_kits_smoke does not know a kit that hangs its base's leaf (tall_board_opening)
## Goal and scope

Outcome: door_leaf_kits_smoke knows a kit that hangs the leaf of the kit it is made from, or the kit tall_board_opening gets the leaf it lacks; whichever the data shows to be the fault.
Evidence: "tall_board_opening has a leaf of its own, installed, or hangs the stone slab" fails on main 2026-12-27 23:45 (storage/rented/results/main-1227-234558-3965315 on arch); green on 2026-12-27 19:31.

## Acceptance

- door_leaf_kits_smoke is green, and still fails for a kit that really has no leaf.

## Validation

door_leaf_kits_smoke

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

## Independent review 2026-12-28 · 1aed817697ef · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1aed817697ef
- verdict: land
- check: door_leaf_kits_smoke
- source: storage/bugfixing-ten-1227/review-2127.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
