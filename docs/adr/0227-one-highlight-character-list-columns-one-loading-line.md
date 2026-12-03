# 0227 — One highlight for everything pressable; the character list's columns; the loading bar is one line
Status: accepted
Confirmed by the user, 2026-12-03 ("ok" to Fable's Q1-Q6, FEAT.475).
Date: 2026-12-03   Decided by: Fable, 2026-12-03, while the user was away; the user may overturn
Tags: ui, hud   Tickets: FEAT.475, FIX.817

## The user's words
> I liked buttons highlights for example.

> dropped important information from the original list - last login, retired or not

> The window is covered by shader loading status. Shader loading may be wider, take less vertical space.

The user, away: "fable is decider for complicated things". Questions Q4, Q5 and Q6 of the review are in FEAT.475.

## Context
Four button looks had three hovers (finding F3); the character select showed three of MUME's list columns (A2); the
loading panel was a card up to six lines tall over the bottom of the open window (L1).

## Decision
1. **Q4, the highlight.** The brass edge that lights round a framed button under the pointer is "the" highlight: every
   button, pill, bare word, column head and row takes under the pointer the `button_hover` ground (rows `row_hover`), a
   1 px `focus` edge and `focus` words; pressed and on keep the pressed ground with an `accent` edge and `title` words;
   a primary's hover brightens its standing edge to `title`. The theme draws it (`HudPalette`); no window overrides
   hover (docs/current/ui-style.md 5.1, 5.3).
2. **Q5, the character list.** Columns Name | Class and level | Race | Last on | Status; Status is empty for ready,
   "● in the game" `good`, "wait N min" `warning`, "retired" `text_dim`. MUME's delete column is shown as "retired";
   retired characters sort last and dim. Where, Rent and Profile stand in the details pane at the right.
3. **Q6, the loading bar in play.** Before a character is in, one line across the bottom edge (28 high, full width
   less 12 a side; windows stand above its band, `WindowPlace.bottom_band()`); once in play ("Settling · you can
   move") the same one line, at most 560 wide, over the action block, gone 4 s after it is ready.

## Amended by the user, 2026-12-03 (Q4)
> I actually was talking about one change previous review introduced - highlighting "default" or "agreeable" choice

The highlight the user liked is the standing mark on a dialog's default or agreeable choice (the primary's 1 px `focus`
edge at rest, as on the start window's "Play online"), not the hover. The hover stays as decided in point 1. Every
window and dialog with a default or agreeable choice marks it the same way, through one helper
(`HudStyle.set_role(button, &"primary")`, also by `HudStyle.window_button(..., &"primary")`, the `WindowPrimary`
theme variation); no window draws its own copy of the look. A disabled primary keeps a faint edge, so the default
still reads while it waits for its input. `tests/window_frame_smoke.gd` counts the windows whose default is not marked
(`tests/hud_style_ratchet.json`, "defaults", only falling).

Point 2, read again the same day from the user's live account list (a correction of a misreading, the coordinator's
call): MUME's Delete column says "retired" for every character of a long-kept account, active ones too (with "free"
or "forever" in the Rent column), so it is a rent state, not a gone character. The Status column shows MUME's word
"retired" as it is; such rows are neither dimmed nor sorted last (MUME's own order stands). The column's times
("13 days") are when MUME deletes an idle character: the details pane's "Delete" row says "in 13 days"; they are
never read as retired.

## Why
The user liked the highlight and asked for one look; MUME's list shows what a player chooses a character by; the
loading line must not cover the window it waits under.

## Consequences
Slice A writes the highlight into the theme; slices B (FIX.817: character select, loading line) and C-F use it.

## Alternatives considered
Q4: the pressed bronze edge or the primary's standing edge as the highlight. Q6: in play show nothing unless the wait
passes 10 s.

## Sources
The Fable UI and UX review of 2026-12-03 (`<storage>/ux-1203/`), FEAT.475.
