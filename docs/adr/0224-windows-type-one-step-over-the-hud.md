# 0224 — Windows' type is one step over the HUD's, and list rows are at the controls' size
Status: accepted (supersedes 0195's numbers, not its split)
Confirmed by the user, 2026-12-03 ("ok" to Fable's Q1-Q6, FEAT.475).
Date: 2026-12-03   Decided by: Fable, 2026-12-03, while the user was away; the user may overturn
Tags: ui, hud   Tickets: FEAT.475

## The user's words
> Char seletion screen uses too big font imho, for example.

> I want a clean, crisp interface with no bullshit and still great looks.

The user, away, on hard calls: "fable is decider for complicated things". Question Q1 of the review is in FEAT.475's
"Question for the user".

## Context
ADR 0195 (2026-11-30) gave windows 18 / 14 / 13 / 12 over the HUD's 16 / 12 / 11 / 10: two steps up, and a label with
no size took the 14 px reading size, so list rows were 14 px. With the project's stretch (130 % in the user's 1040 px
window, ADR 0225) a 14 px name drew at about 18 px: the "too big font" of the character select (the Fable review of
2026-12-03, findings F1, F2, A3; `<storage>/ux-1203/FINDINGS.md`).

## Decision
Windows map the HUD's sizes one step up, not two: TINY 11, SMALL 12, BODY 13, TITLE 14, WINDOW (a window's title) 16,
HERO 20 (`HudStyle.WINDOW_TYPE`, `window_type()`). A list or table row is SMALL in every column, never BODY; emphasis in
a row is colour and weight. Window controls keep the 28 px target (`WINDOW_HIT`). The in-play HUD keeps its sizes.

## Why
The user's words name the type as too big; 0195's choice of a separate, larger window scale stays (windows are read,
the HUD glanced at), only its distance from the HUD shrinks. With ADR 0225's slower growth the name in the character
list goes from about 18 px to about 14 px on the user's screen.

## Consequences
Supersedes ADR 0195's numbers (18 / 14 / 13 / 12); its split (windows larger than the HUD) stands. docs/current/ui-style.md
2.2-2.3 hold the table. Slices B-F size their rows at SMALL (`ListRow` does).

## Alternatives considered
Keep 0195's numbers and only make list rows smaller (the review's alternative for Q1).

## Sources
The Fable UI and UX review of 2026-12-03 (`<storage>/ux-1203/`), FEAT.475, `src/runtime/hud/hud_style.gd`.
