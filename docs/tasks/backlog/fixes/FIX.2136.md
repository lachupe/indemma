---
id: "FIX.2136"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise inventory_smoke and inventory_operations_smoke against the acceptance cases"}
topic_plan: "self"
fast_check: "inventory_smoke"
deep_check: "inventory_operations_smoke"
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
