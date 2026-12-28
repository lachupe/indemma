---
id: "FEAT.840"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Exercise TestCombatLines and loot_dialog_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "TestCombatLines"
deep_check: "loot_dialog_smoke"
review: {"reviewer": "reviewhighbags", "model": "Codex high", "day": "2026-12-28", "sha": "ad2488b70e", "verdict": "land", "check": ["loot_dialog_smoke", "indemma-libs:TestSpeech", "indemma-libs:TestCombatLines"], "source": "storage/readings/indemma-info/bags2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
stage: "handed-over"
branch: "feat/coin-loot-1227@78062f1a1f"
worktree: "mume3d-coin"
stage_note: "Merged deb2541994. Repaired malformed container and score handling, give click and simulated movement. Landing gate passed including all 20 suites."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-coin", "branch": "feat/coin-loot-1227@78062f1a1f", "started": "2026-12-28T08:52:35Z"}
---

# FEAT.840 — Optional coin looting after verified mob kills
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> Optional coin looting. Adapt WebCockpit’s idea.

## Acceptance

- Keep off by default. Require kill and XP evidence, distinguish disappearing undead, suppress duplicates and avoid blind actions during combat.

## Validation

Coin loot smoke and indemma-libs TestCombatLines and TestSpeech. Synthetic checks only. No live character session.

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
- check: loot_dialog_smoke, indemma-libs:TestSpeech, indemma-libs:TestCombatLines
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
