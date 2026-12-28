---
id: "FIX.2135"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise inventory_model_smoke and inventory_actions_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "inventory_model_smoke"
deep_check: "inventory_actions_smoke"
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
