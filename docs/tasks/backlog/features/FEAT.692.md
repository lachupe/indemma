---
id: "FEAT.692"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each migrated house uses a single complete renderer. Retire old house dispatch only at zero uncovered house spans, retaining unrelated cave, fortification and bespoke uses."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare the old house inventory with plan ownership, detecting missing, duplicated and unsupported plots."
deep_check: "After approval verify each family across distance, entry, reload and cutaway. Check non-house consumers and prevent legacy house calls recurring."
---

# FEAT.692 — Retire legacy house walls by verified building coverage
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Retire legacy house walls by verified building coverage. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FEAT.690, FEAT.691 and user review. Cases include MAPEDIT.1453 and FIX.793.
Capture rooms: 117690, 117078, 117710

Fact and owner: side.stretch_owner in bake/side_pieces/side_stretches.py.

## Acceptance

- Each migrated house uses a single complete renderer. Retire old house dispatch only at zero uncovered house spans, retaining unrelated cave, fortification and bespoke uses.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Compare the old house inventory with plan ownership, detecting missing, duplicated and unsupported plots.

Deep check — After approval verify each family across distance, entry, reload and cutaway. Check non-house consumers and prevent legacy house calls recurring.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

## Handoff / resume

2026-12-20 CET. Local prototype only. Start with the focused check above. Keep open through independent review and user recheck.
