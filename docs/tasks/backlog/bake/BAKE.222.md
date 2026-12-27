---
id: "BAKE.222"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "Report actual candidate counts, index cost, peak memory and step 7k time. Keep only a measured speedup with identical bytes."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "test_cave_shell_ways.py and test_cave_shell_closed.py with overlapping boundaries, multiple storeys and owner changes."
deep_check: "compare complete opening sets and packed cave bytes in small and large frames including Moria for clean, resumed and edited inputs."
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake"]
stage: "in-progress"
branch: "perf/222-cave-shell-1227"
worktree: "mume3d-bake222"
stage_note: "profile 7k first, fix the measured top cost"
assignment: {"session": "29a42101-26b3-5da6-908d-7615aaec9d97", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bake222", "branch": "perf/222-cave-shell-1227", "started": "2026-12-27T19:00:37Z"}
---

# BAKE.222 — Profile cave centre and ruined-wall membership scans in step 7k
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

In bake/cave_shell/rooms.py measure frame-wide room tests per shell centre and quarter-cell sample of eligible ruined walls. Compare ordered storey and cell buckets in large frames if justified. Use the FEAT.754 openings base and coordinate with BAKE.212 outline searches and BAKE.213 mixed normals. Those have different queries.

## Acceptance

- Preserve strict interior, first matching room, sample order and mutable owner reads during traversal. Include rooms spanning multiple cells. Openings and packed shells must remain identical.
- Report actual candidate counts, index cost, peak memory and step 7k time. Keep only a measured speedup with identical bytes.

## Validation

- Fast check with test_cave_shell_ways.py and test_cave_shell_closed.py with overlapping boundaries, multiple storeys and owner changes.
- Deeper check with compare complete opening sets and packed cave bytes in small and large frames including Moria for clean, resumed and edited inputs.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
