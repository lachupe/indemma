---
id: "FIX.1151"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "412091a45d5c 2026-12-15"
closed: "2026-12-16"
---

# FIX.1151 — Keep combat notices readable and correctly targeted during bursts

## Goal and scope

Keep the change stream legible during bursts. EffectNotices.line_rect owns hud.notice_row for drawing and hit testing.

## Acceptance

Adjacent rows stay apart as they drift. A refreshed line is current for eviction. A new session clears the previous notices.

## Validation

drift_toasts_smoke, hud_lower_right_smoke, char_moments_smoke, combat_smoke, fight_keys_smoke and tools/quick_gate.sh.

## Decisions and evidence

The old animation moved the older lines into the new one and used stationary hit targets. One clipped stack now moves together. An offline burst exercise delivered 5,184 blows in 216 batches across every palette and scale, with changing targets, notices and Settings open and closed. This measures event handling and layout only.

## Closure on 2026-12-16

412091a45d moved notices and hit targets together. The offline burst covered 5,184 blows in 216 batches across palettes and scales.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
