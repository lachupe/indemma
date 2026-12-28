---
id: "FIX.2134"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise TestItemLines and TestCommandRunner against the acceptance cases"}
topic_plan: "self"
fast_check: "TestItemLines"
deep_check: "TestCommandRunner"
---

# FIX.2134 — Recognise missed equipment changes without mistaking campfire or container actions for gear
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> Equipment detection. Add missing MUME message variants.

## Acceptance

- Recognise awkward wield, cover and put over or around equipment messages. Exclude campfires and non-equipment actions.

## Validation

indemma-libs TestItemLines and TestCommandRunner. Synthetic checks only. No live character session.

## Decisions and evidence

Use existing MMapper packages and Indemma session readers. Evidence in storage/readings/indemma-info/.

## Handoff / resume

Review and gate the combined client and core branches before landing.
