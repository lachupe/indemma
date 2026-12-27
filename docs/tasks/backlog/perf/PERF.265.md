---
id: "PERF.265"
kind: "perf"
status: "open"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["8032cdc7f8d7c299210acfc4157bbdbe"]
---

# PERF.265 — Game messages are read faster than the capped frame rate
## Goal and scope

Request (the user, in game, 2026-12-27): "performance idea - may be we need to allow faster networking processing even when fps is capped to 30? like allow more engine runs to process networking"
Outcome: measure how long a message waits for the next frame at a 30 fps cap, and shorten it if it matters.

## Acceptance

- The added delay from arrival to handling is measured at caps of 30 and 60; a change is made only if it lowers that number without costing frame time.

## Validation

The measured delay before and after.

## Decisions and evidence

An idea of the user's, to be measured first.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
