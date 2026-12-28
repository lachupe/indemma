---
id: "FEAT.841"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise char_items_smoke and TestCommandRunner against the acceptance cases"}
topic_plan: "self"
fast_check: "char_items_smoke"
deep_check: "TestCommandRunner"
---

# FEAT.841 — Bound an inventory read with two info markers and preserve hard timeout
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> send info with first marker, send inventory command, send info with second marker. But still, cap it with a timeout as before

## Acceptance

- Use opt-in quiet version 4 boundaries for important inventory and equipment reads. Respect the shared burst budget. A processed command may still have an unreadable reply. Retain the five second core timeout.

## Validation

char_items_smoke, quiet_read_smoke and indemma-libs TestCommandRunner. Synthetic checks only. No live character session.

## Decisions and evidence

Use existing MMapper packages and Indemma session readers. Evidence in storage/readings/indemma-info/.

## Handoff / resume

Review and gate the combined client and core branches before landing.
