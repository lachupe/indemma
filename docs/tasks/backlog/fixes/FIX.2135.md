---
id: "FIX.2135"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Exercise inventory_model_smoke and inventory_actions_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "inventory_model_smoke"
deep_check: "inventory_actions_smoke"
review: {"reviewer": "reviewhighbags", "model": "Codex high", "day": "2026-12-28", "sha": "ad2488b70e", "verdict": "land", "check": ["inventory_model_smoke", "room_contents_smoke", "inventory_actions_smoke"], "source": "storage/readings/indemma-info/bags2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
stage: "handed-over"
branch: "feat/coin-loot-1227@78062f1a1f"
worktree: "mume3d-coin"
stage_note: "Merged deb2541994. Repaired malformed container and score handling, give click and simulated movement. Landing gate passed including all 20 suites."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-coin", "branch": "feat/coin-loot-1227@78062f1a1f", "started": "2026-12-28T08:52:35Z"}
---

# FIX.2135 — Protect partial container listings and invalidate ambiguous container identities
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> Partial container listings. An interrupted listing can replace previous contents and display a misleading item count. Container identity. Strengthen tracking when identical backpacks or pouches change position.

## Acceptance

- Preserve completeness across both room and personal caches. Suppress misleading counts and unsafe actions. Retire indistinguishable snapshots on refresh.

## Validation

inventory_model_smoke, inventory_actions_smoke, char_items_smoke and room_contents_smoke. Synthetic checks only. No live character session.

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
- check: inventory_model_smoke, room_contents_smoke, inventory_actions_smoke
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
