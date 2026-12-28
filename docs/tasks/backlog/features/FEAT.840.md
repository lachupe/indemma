---
id: "FEAT.840"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise TestCombatLines and loot_dialog_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "TestCombatLines"
deep_check: "loot_dialog_smoke"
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
