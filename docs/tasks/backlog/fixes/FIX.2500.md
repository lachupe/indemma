---
id: "FIX.2500"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "ABR caves"
verification: {"test": "Water side passages retain their opening and swim movement without requesting visible treads, while ordinary stairs and slopes keep their geometry."}
topic_plan: "self"
fast_check: "Exercise underwater side passage, return direction, real stairs and slope controls"
deep_check: "Verify swimming connections at 119150\u2013119152 and 17671\u201317674, preserving the upper stair to 119151"
stage: "handed-over"
branch: "fix/abr-water-0101@54c3a14ec9"
worktree: "mume3d-abr-water"
stage_note: "Independent code review passed. Shared refresh and bake needed. Gate pending."
assignment: {"session": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "name": "ABR caves", "machine": "archalpha", "worktree": "mume3d-abr-water", "branch": "fix/abr-water-0101@54c3a14ec9", "started": "2026-12-31T23:32:12Z"}
implementers: ["01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "ABR caves"]
review: {"reviewer": "swim_review", "model": "GPT-6.3-Codex", "day": "2027-01-01", "sha": "54c3a14ec9c8", "verdict": "land", "check": ["test_ground_ways.py", "test_cave_shell_ways.py"], "remaining": "Check lighting and movement in the next shared bake.", "source": "storage/readings/abr-design/swim-review.md", "topic": {}, "recorded_by": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7"}
---

# FIX.2500 — Keep submerged cave passages free of stair geometry while retaining their openings
## Goal and scope

> Start with major layout reconstruction where needed and then continue with fixes

The Ancient Broken Road study (knowledge proposals/abr-design-2026-12-31/solutions.md) found that both ends of a submerged side passage request steps. Preserve shell openings, commands, discovery and the upper stair. Use the existing shared passage and rendering owners, with no room exceptions.

## Acceptance

- Both halves of a water-classified side passage retain the opening and swimming movement without requesting visible treads.
- Explicit dry stairs and slopes keep their geometry. Check the stair above the Swirling Pool separately from the swim below.

## Validation

tests/test_ground_ways.py and tests/test_cave_shell_ways.py

## Decisions and evidence

The local way records request steps on the swim from 119150 to 119152 and also from 17671 to 17674. The control route goes from 119150 up to 119151. Keep its stairs.

## Handoff / resume

Worktree mume3d-abr-water. Changes to bake code go with the next shared bake.

## Note 2027-01-01

Saved-map replay retains all four swim profiles, passages and routes, plus both dry stair anchors. 340 Python tests plus replay passed. Changes wake bake steps 3l, 6e, 6w, 8, 8s. Refresh found once with the ABR layout. Next shared bake and checks cost 30–60 minutes or more. No separate bake. In-game swim movement and lighting remain to check.

## Independent review 2027-01-01 · 54c3a14ec9c8 · swim_review

- reviewer: swim_review
- model: GPT-6.3-Codex
- day: 2027-01-01
- sha: 54c3a14ec9c8
- verdict: land
- check: test_ground_ways.py, test_cave_shell_ways.py
- remaining: Check lighting and movement in the next shared bake.
- source: storage/readings/abr-design/swim-review.md
- recorded_by: 01a2cdfa-5f28-7241-b456-a11daeb1c7a7
