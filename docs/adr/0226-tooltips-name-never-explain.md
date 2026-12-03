# 0226 — Tooltips in play name things; they never explain
Status: accepted (supersedes 0115 in part); amended by the user 2026-12-03 (game-information hovers explain)
Confirmed by the user, 2026-12-03 ("ok" to Fable's Q1-Q6, FEAT.475).
Date: 2026-12-03   Decided by: Fable, 2026-12-03, while the user was away; the user may overturn
Tags: ui, hud   Tickets: FEAT.475

## The user's words
> Similar proper UX imporvements are very welcome. Tooltips, separators, reaction in clicks, position and size of items

The user, away: "fable is decider for complicated things". Question Q3 of the review is in FEAT.475.

## Context
ADR 0115 (2026-09-24) says "No need for extra tooltips in non-editor mode", with hover cards for mobs and items and
the zone name as exceptions. The code carries about 50 `tooltip_text` lines in play, many on icon-only controls the
user asked for, some sentences of help (finding F6). The user now lists "Tooltips" among the wanted improvements.

## Decision
Tooltips are allowed in play, only to name: (a) an icon-only control, its name and key ("Inventory · I"); (b) an
effect, mode or state icon, its name and known length; (c) a disabled control, why, in one line; (d) a truncated text,
the full text; (e) a figure or abbreviation, its long name and age; (f) the hover cards the user asked for (mob, item,
zone). Never a sentence of help, never on a control whose words already say it, never the only place a fact, a
consequence or a price is said, never where a value came from (that stays in the editor, 0115's own case). One look
(the theme's TooltipPanel: `surface_window`, 1 px `outline`, SMALL `text`), after 0.5 s. `tests/tooltips_smoke.gd`
holds that a tooltip never repeats its control's words and counts icon-only controls without one;
`tests/test_hud_style_contract.py` forbids a tooltip literal of two sentences or over 80 characters.

## Why
Icons need names and disabled controls need reasons; help sentences are clutter ("no bullshit"). Naming keeps 0115's
intent (the play screen does not explain itself) while matching what the user asked for since.

## Consequences
Supersedes ADR 0115 in part: tooltips that name are allowed in play; 0115's rule against explanations stands. Help
sentences become a dim line under their row (each slice its own controls).

## Alternatives considered
Keep 0115 and remove the tooltips that are not its named exceptions (the review's alternative for Q3).

## Amended by the user, 2026-12-03
> Actually i'd like to keep things like item stats, spells info, additional effect info and may be some more. For the normal UI - i am fine. Possibly we need to remove the tooltip that shows info where the props came from. Keep that for the room info details

The rule from now on, over the Decision above where they differ:
- **Game-information hovers explain freely**: a hover about a game thing, an item's stats (the item card), a spell's or
  skill's info (the skills window's card, K3), an effect's info (the effects row, the troubles' column and the notices:
  its name, what it does, how long is left), and similar (a mob, a figure). They may run to sentences and lines. Each
  is set through `HudStyle.game_info()`, the one marker (`HudStyle.GAME_INFO`), and the tooltip checks pass over it.
- **Plain UI controls only name**, as the Decision says (a)-(e): names, keys, reasons for a disabled control, full
  text, long names.
- **No provenance hovers in play**: where a prop, a value or a placement came from (the rule, the hand line, the room's
  words) is never in a hover; it lives in the room's details (the room details window's Props section) only. The prop
  hover (`PropTooltip`) names the prop and no more.

## Sources
The Fable UI and UX review of 2026-12-03 (`<storage>/ux-1203/`), FEAT.475, docs/current/ui-style.md section 7.
