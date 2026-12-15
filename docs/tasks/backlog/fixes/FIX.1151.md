---
id: "FIX.1151"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "412091a45d5c 2026-12-15"
stage: "shots"
branch: "fix/ux-review-dec14"
stage_note: "landed 2026-12-15; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
