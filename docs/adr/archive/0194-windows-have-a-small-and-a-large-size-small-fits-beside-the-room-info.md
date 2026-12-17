# 0194 — Windows have a small and a large size: small fits beside the room info, large may cover it; small when logged in, large offline and before login
Status: superseded by [0235](0235-windows-take-the-area-up-to-the-player-frame.md)
Date: 2026-11-30   Decided by: the user
Tags: ui, hud   Tickets: FIX.739

## The user's words
> We need to differentiate here. Some windows are more important then room info, or are drawn long before it appears.
> Character list (account screen) Comes BEFORE the room info appears.

> Actually thats about it, only windows that are drawn before the user logged in may be drawn in full.
> Idea - each window may offer max and minimal sizes. Add min and max button on top right. Default when logged in -
> min, default when offline - max

Asked whether the large size may cover the room info panel: "Large may cover room".

## Context
FIX.739 (the dialogs review of 2026-11-30) found four windows wider than the room beside the room panel at 1280 × 800
with the panel at its widest: the account screen (character list), Keys and aliases, the shop, the offline profiles.
The first fix narrowed every one of them. The account screen and the offline profiles stand before any room is shown,
so the room panel does not limit them.

## Decision
- A window taken in by Hud.add_popup() that fits itself to the room (FIX.739's fit_room(): today the account screen,
  the shop, Keys and aliases) has two sizes. **Small** fits the free region beside the room info panel. **Large** is
  fitted to the whole screen (WindowPlace.large_region()) and may stand over the room info panel. A window that does
  not narrow has one size and stands beside the panel as before.
- A drawn button at the window head's top right, left of the close "×", switches between them while the room panel
  shows (before a character is in the two are the same, and the button is hidden). The window keeps the choice until
  it closes.
- The default (WindowPlace.default_large(), from MapGate's `in_game` and `offline`): **small** while a character is
  in the game online (logged in); **large** offline (a profile played without MUME) and before a character is in the
  game (start, login, character list, offline profiles).
- Only windows drawn before login stand in full by default; every in-game window opens small.
- The large map (M) still covers the room info as before.

## Why
The user's: in play the room info comes first and windows give way to it; offline and before login there is no game
to read beside them, so they open whole. Either way the player can switch.

## Consequences
- Refines FIX.451's rule (a window never stands over the room info panel): it holds for a window at its small size.
- tests/window_fit_smoke.gd measures every window small beside the room panel, and the large size against the screen.
- The review's other tickets (FEAT.431-438) build on these two sizes.

## Sources
FIX.739; the dialogs review (docs/reviews/mume3d-dialogs-ux-review.pdf); the user, 2026-11-30, in the UI fixes session.
