---
id: "FIX.1150"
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

# FIX.1150 — Refresh framed buttons with the active palette and keep reopened dialogs in front

## Goal and scope

Keep button colours and room details in sync with ui.look (UiTheme.write). DialogStack.front owns window.front, including a request for a window that is already visible.

## Acceptance

Switching palettes refreshes all button states. Escape closes the last window the player brought forward.

## Validation

hud_palette_smoke, window_front_smoke, room_window_interaction_smoke and tools/quick_gate.sh.

## Decisions and evidence

The palette sweep found 40 stale properties. Framed buttons now use the existing token styles. Reopening Settings with Log open failed in all 54 combinations of three palettes, six scale settings and three display sizes. The headless rerun passed the ordering checks and all 486 tab layouts. Rendered review remains separate.
