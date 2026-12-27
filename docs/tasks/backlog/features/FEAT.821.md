---
id: "FEAT.821"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No marker is treated as proof of command success and combat stays gated absent approval"}
topic_plan: "self"
fast_check: "Model heartbeat capacity, rejected commands, delayed actions and queue clear"
deep_check: "Compare recorded timing with MUME instant command limits and controlled live evidence before changing combat policy"
---

# FEAT.821 — Evaluate queue checkpoints and instant info timing before combat exceptions

## Goal and scope

User, 2026-12-27

> We need to check if info command takes command cycles. May be it does not and then the ban may be lifted. (VERY MPORTANT)

Assess a sparse queue checkpoint requested by the user after ten commands and before further input. Keep FIX.714 until a decision on combat.

## Acceptance

- Compare zero through five preceding instant commands with a following normal action. Measure latency using server responses rather than prompts. Test casts, failed commands, user aliases, interrupted commands, disconnect, pager and queue clears.
- Mark only progress through the transmitted prefix. Never infer success or animation completion. Avoid injecting a marker into the editor, paging, combat or password input. Only use live character with user present and advance notice.

## Validation

CommandRunner and SessionGate. Exercise TestCommandFlow and TestCommandRunner with recorded sequences. See checks above.

## Decisions and evidence

MUME news 2693 allows up to four instant commands ahead of any command in a heartbeat. WebCockpit stage 77 lines 911–931 measured four info plus look in one heartbeat, info after four looks in the fifth. Their combat experiment checked output shape, not saturation. https://ewww.mume.org/news/game/2693.php [Measurements](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/stages/77-character-pane.md#L911)

## Handoff / resume

Source comparison and refinement, 2026-12-27.
