# 0263 — Settings categories are tabs along the top
Status: accepted
Date: 2026-12-05   Decided by: the user (via the coordinator)
Tags: ui, hud, settings   Tickets: FIX.918, FEAT.432

## The user's words
> "Where did the tabs go from the graphics and settiongs? This takes too much horizontal space? Shall we go back to tabs above?"

The coordinator asked: "should Settings get its tabs back along the top instead of the list down the left side? I
recommend yes." The user: "Yes".

## Context
FEAT.432 (the dialogs review, and the picture verdict of 2026-12-03) put the seven Settings categories in a rail down
the left of the page (a compact drop-down where the region was narrow). FIX.918 then laid the page's groups out in
columns (WindowColumns) where the window is short and wide; the rail took about 180 px of that width.

## Decision
The Settings window shows its seven categories as tabs along the top, the TabContainer's own tab bar (themed by
UiTheme), at every width. The rail and the compact drop-down are gone. The page under the tabs takes the window's
full width, which WindowColumns.spread() uses for the page's columns. Everything else stands: one control x per column,
each page scrolling on its own and keeping its place, the window's size rule (ST1). Graphics is not made a tab of its
own beyond the category it already is; the Graphics dialog stays one column.

## Why
The user found the rail took too much horizontal space and wanted the tabs back above the page.

## Consequences
Replaces the rail and the compact selector of FEAT.432 (the 2026-12-03 UX verdict's rail); no ADR recorded them.
tests/settings_window_smoke.gd checks the tabs along the top at every width.

## Sources
FIX.918, FEAT.432; src/runtime/hud/settings_window.gd; the coordinator's message, 2026-12-05.
