---
id: "FEAT.840"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise TestCombatLines and loot_dialog_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "TestCombatLines"
deep_check: "loot_dialog_smoke"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
landed: "048c84603690 2026-12-28"
landed_work: "4990a641302c"
review: {"reviewer": "reviewhighbags", "model": "Codex high", "day": "2026-12-28", "sha": "ad2488b70e", "verdict": "land", "check": ["loot_dialog_smoke", "indemma-libs:TestSpeech", "indemma-libs:TestCombatLines"], "source": "storage/readings/indemma-info/bags2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "landed": "048c84603690 2026-12-28"}
stage: "live"
stage_note: "Missing to close: a review of what landed (6 commit(s) with changes after the judged ad2488b70e) \u00b7 planned: scenario \u00b7 Exercise TestCombatLines and loot_dialog_smoke against the acceptance cases"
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
