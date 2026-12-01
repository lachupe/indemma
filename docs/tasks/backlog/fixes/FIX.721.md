---
id: "FIX.721"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 0c1ef55fe (2026-11-30) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.721 — The data collection program's dialog opens over the start panel on a first start
## Goal and scope

On a first start (the laptop's R4 release try, 2026-11-30) the data collection program's dialog (FEAT.281,
DataProgramDialog) opens over the start panel: FindsShare._ready() calls open_program() at once when `offer_on_start`
and should_offer() (not in the program, not asked yet), before the player has chosen anything. Owned paths:
src/runtime/features/finds_share.gd (the offer), the start panel's and the session's signals for "in the game".

## Acceptance

- On a first start the start panel stands alone; the program's dialog is offered once, after the first login, when the
  session is quiet by FIX.714's test (no fight in the room, a few seconds after the player's last command and its
  answer: SessionGate.auto_wait()), never over the start panel or the account menu (the coordinator, 2026-11-30).
- Game › Data collection program… still opens it at any time; once answered it is not offered again.

## Validation

A smoke: a fresh FindsShare with offer_on_start, no session: no dialog; then the session's in-game signal: the dialog
once. quick_gate.

## Decisions and evidence

- Not intended (UI fixes session, 2026-11-30): the banner was meant for a player in the game, not before the start panel.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: branch fix/data-offer-after-login-1130
Implemented: FindsShare no longer opens the dialog in _ready(); it sets offer_waiting, and offer_when_quiet() (each
frame) makes the offer once the gate says the character is in the game and auto_wait() is empty.
Validation: tests/finds_share_smoke.gd offer_after_login(): waits at start and at the account menu, just after login, in a
fight; offered once when quiet.
Next action: none after landing; a live first start by the user (the laptop's R4 try) confirms it.
Blockers / unverified: none
