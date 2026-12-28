---
id: "BAKE.222"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Report actual candidate counts, index cost, peak memory and step 7k time. Keep only a measured speedup with identical bytes."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "test_cave_shell_ways.py and test_cave_shell_closed.py with overlapping boundaries, multiple storeys and owner changes."
deep_check: "compare complete opening sets and packed cave bytes in small and large frames including Moria for clean, resumed and edited inputs."
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake"]
landed: "afd5dd6c864f 2026-12-28"
landed_work: "afd5dd6c864f"
review: {"reviewer": "fresh reviewer", "model": "Claude Sonnet", "day": "2026-12-27", "sha": "485f5abd62b9", "verdict": "land", "check": ["test_cave_shell_shared.py"], "measured": "CPU s on replayed tasks, before to after: Goblin-town 415.5 to 200.3, Moria 398.1 to 142.3, 64 other frames 519 to 414 (not strictly paired)", "remaining": "step 7k wall time, peak memory and whole-file equality from the landing bake", "source": "<storage>/topics/bake-222-1227/review.md", "topic": {}, "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97", "landed": "afd5dd6c864f 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Independent review 2026-12-27 · 485f5abd62b9 · fresh reviewer

- reviewer: fresh reviewer
- model: Claude Sonnet
- day: 2026-12-27
- sha: 485f5abd62b9
- verdict: land
- check: test_cave_shell_shared.py
- measured: CPU s on replayed tasks, before to after: Goblin-town 415.5 to 200.3, Moria 398.1 to 142.3, 64 other frames 519 to 414 (not strictly paired)
- remaining: step 7k wall time, peak memory and whole-file equality from the landing bake
- source: <storage>/topics/bake-222-1227/review.md
- recorded_by: 29a42101-26b3-5da6-908d-7615aaec9d97

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
