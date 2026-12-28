---
id: "FIX.2136"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Exercise inventory_smoke and inventory_operations_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "inventory_smoke"
deep_check: "inventory_operations_smoke"
review: {"reviewer": "reviewhighbags", "model": "Codex high", "day": "2026-12-28", "sha": "e009c9fdb4", "verdict": "land", "check": ["inventory_smoke", "inventory_operations_smoke"], "source": "storage/readings/indemma-info/bags2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
stage: "handed-over"
branch: "feat/coin-loot-1227@78062f1a1f"
worktree: "mume3d-coin"
stage_note: "Merged deb2541994. Repaired malformed container and score handling, give click and simulated movement. Landing gate passed including all 20 suites."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-coin", "branch": "feat/coin-loot-1227@78062f1a1f", "started": "2026-12-28T08:52:35Z"}
---

# FIX.2136 — Reconcile source and destination after uncertain transfers and refresh visible container first
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> Transfer reconciliation. Verify both source and destination after ambiguous moves. Container freshness. Refresh affected containers selectively, especially the currently visible one.

## Acceptance

- Recheck affected endpoints in visible-first order after refreshing carried state. Never replay a mutation or claim success after a cut listing.

## Validation

inventory_smoke and inventory_operations_smoke. Synthetic checks only. No live character session.

## Decisions and evidence

Use existing MMapper packages and Indemma session readers. Evidence in storage/readings/indemma-info/.

## Handoff / resume

Review and gate the combined client and core branches before landing.

## Independent review 2026-12-28 · ad2488b70e · reviewhighbags

- reviewer: reviewhighbags
- model: Codex high
- day: 2026-12-28
- sha: ad2488b70e
- verdict: land
- check: inventory_smoke, inventory_operations_smoke
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-28 · e009c9fdb4 · reviewhighbags

- reviewer: reviewhighbags
- model: Codex high
- day: 2026-12-28
- sha: e009c9fdb4
- verdict: land
- check: inventory_smoke, inventory_operations_smoke
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
