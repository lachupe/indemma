# 0225 — One UI scale setting; Auto grows half as fast as the window
Status: superseded by 0491
Confirmed by the user, 2026-12-03 ("ok" to Fable's Q1-Q6, FEAT.475).
Date: 2026-12-03   Decided by: Fable, 2026-12-03, while the user was away; the user may overturn
Tags: ui, hud   Tickets: FEAT.475

## The user's words
> Char seletion screen uses too big font imho, for example.

> properly sized dialogs

The user, away: "fable is decider for complicated things". Question Q2 of the review is in FEAT.475.

## Context
`project.godot` stretches canvas items over a 1280 x 800 design size (aspect expand) with no owner of the scale: the
whole interface, the in-play HUD too, was drawn at `min(width / 1280, height / 800)`, 130 % in the user's 1040 px
window and 270 % on a 4K screen, with no setting (finding F1).

## Decision
One owner, `UiScale` (`src/runtime/hud/ui_scale.gd`), sets the root window's `content_scale_factor` so that the
interface is drawn at `UiScale.total()`. The setting is View › Interface › UI scale: Auto (default), 85, 100, 115, 130,
150 %, kept in map-loader.json as `ui_scale` and applied when the HUD's settings are restored and at every resize.
Auto is `1 + 0.5 * (stretch - 1)` rounded down to 5 % (1080 px 115 %, 1440 px 140 %, 2160 px 185 %). No setting goes past
the stretch itself, so the interface never has less room than the design size; below the design size the stretch
shrinks it as before. Nothing else scales the interface.

## Why
The interface should grow with a larger screen, but not as fast as the screen: text and windows stay readable on a
4K screen without taking the screen. A step lets the player choose; the cap keeps every layout's least room.

## Consequences
The stretch settings in project.godot stay. `tests/window_fit_smoke.gd` checks the windows at 100 % and at the 150 %
step. The Settings window's row for it is slice F's (ST6).

## Alternatives considered
Keep today's growth and add only the manual steps (the review's alternative for Q2).

## Sources
The Fable UI and UX review of 2026-12-03 (`<storage>/ux-1203/`), FEAT.475.
