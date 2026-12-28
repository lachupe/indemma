---
id: "FIX.2134"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Exercise TestItemLines and TestCommandRunner against the acceptance cases"}
topic_plan: "self"
fast_check: "TestItemLines"
deep_check: "TestCommandRunner"
review: {"reviewer": "reviewhighbags", "model": "Codex high", "day": "2026-12-28", "sha": "indemma-libs:7286c77", "verdict": "land", "check": ["indemma-libs:TestItemLines"], "source": "storage/readings/indemma-info/bags2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
stage: "handed-over"
branch: "feat/inventory-markers@7286c77"
worktree: "mume3d-coin"
stage_note: "indemma-libs only. Nine CTest suites pass. Pair with feat/coin-loot-1227 @ e009c9fdb4."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-coin", "branch": "feat/inventory-markers@7286c77", "started": "2026-12-28T01:41:08Z"}
---

# FIX.2134 — Recognise missed equipment changes without mistaking campfire or container actions for gear
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> Equipment detection. Add missing MUME message variants.

## Acceptance

- Recognise awkward wield, cover and put over or around equipment messages. Exclude campfires and non-equipment actions.

## Validation

indemma-libs TestItemLines and TestCommandRunner. Synthetic checks only. No live character session.

## Decisions and evidence

Use existing MMapper packages and Indemma session readers. Evidence in storage/readings/indemma-info/.

## Handoff / resume

Review and gate the combined client and core branches before landing.

## Independent review 2026-12-28 · indemma-libs:7286c77 · reviewhighbags

- reviewer: reviewhighbags
- model: Codex high
- day: 2026-12-28
- sha: indemma-libs:7286c77
- verdict: land
- check: indemma-libs:TestItemLines
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
