---
id: "FIX.2500"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Water side passages retain their opening and swim movement without requesting visible treads, while ordinary stairs and slopes keep their geometry."}
topic_plan: "self"
fast_check: "Exercise underwater side passage, return direction, real stairs and slope controls"
deep_check: "Verify swimming connections at 119150\u2013119152 and 17671\u201317674, preserving the upper stair to 119151"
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
