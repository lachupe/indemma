---
id: "FEAT.870"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Nested actions are offered only for selectors proven to address the correct parent and child"}
topic_plan: "docs/plan/dialog-reads.md"
fast_check: "inventory_model_smoke with two identical outer bags"
deep_check: "inventory_actions_smoke replay of MUME success and refusal messages"
---

# FEAT.870 — Establish which nested container operations MUME supports

## Goal and scope

User, 2026-12-28 — “Nested containers. Investigate what MUME permits and expose it where supported.”

Determine what MUME can name and inspect at each depth before extending the inventory window.

## Acceptance

- Record supported and refused combinations for carried, worn and room containers. Distinguish storing a bag from addressing its contents while nested.
- Test two identical outer bags, a closed inner bag and a changed parent. Never substitute a top-level selector or reuse a listing from another parent.
- If direct addressing is unsupported, document the limitation and keep ordinary manual actions. Otherwise require exact path evidence before offering nested commands and verify both ends after a move.

## Validation

Start with MUME help and existing captures. Replay anonymized responses in inventory_model_smoke and inventory_actions_smoke. Use an attended session only for unresolved cases.

## Decisions and evidence

FIX.2135 and FIX.2136 cover direct container identity and reconciliation. Neither establishes nested addressing.
