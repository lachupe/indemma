---
id: "FIX.2060"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["863c7b25194d179738760dade5428d5b"]
verification: {"scenario": "The group card shows no gtell word"}
topic_plan: "self"
fast_check: "group and comms smokes"
deep_check: "landing gate"
---

# FIX.2060 — Remove the gtell words from under a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "remove gtell from under group member avatar"
Outcome: the `gtell` words under the group cards go; the group tell stays on its key and command.

## Acceptance

- Nothing stands under the group cards with a group.
- The group tell key and `#prompt gtell:` still work.

## Validation

The group smokes; no `gtell` button node is made.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/863c7b25194d179738760dade5428d5b.webp`. Made by `src/runtime/hud/group_asks.gd` (`gtell`).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
