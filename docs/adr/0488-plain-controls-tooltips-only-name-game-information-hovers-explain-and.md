# 0488 — Plain controls' tooltips only name, game-information hovers explain, and provenance stays out of play
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-09-24 to 2026-12-03)   Decided by: the user; the naming rule by an adviser, confirmed and amended by the user 2026-12-03
Tags: ui, hud   Tickets: FEAT.475, FEAT.6
Replaces: 0115, 0226

## Evidence
- 2026-09-24: "No need for extra tooltips in non-editor mode."
- 2026-12-03: "i'd like to keep things like item stats, spells info, additional effect info and may be some more. For the normal UI - i am fine. Possibly we need to remove the tooltip that shows info where the props came from. Keep that for the room info details".

## Decision
1. **A plain control's tooltip only names**: an icon-only control, its name and key; an effect, mode or state icon, its name and known length; a disabled control, why, in one line; a truncated text, the full text; a figure or abbreviation, its long name and age. (from 0226)
2. Never a sentence of help (that is a dim line under the row), never on a control whose words already say it, never the only place a fact, a consequence or a price is said. (from 0226)
3. **Game-information hovers explain freely**, over sentences and lines: an item's stats, a spell or skill, an effect (its name, what it does, how long is left), a mob, a figure, a zone's name. Each is set through the one marker, `HudStyle.game_info()`, which the tooltip checks pass over. (from 0226, 0115)
4. **No provenance hovers in play**: where a prop, a value or a placement came from, how sure it is, or what state lies behind a look, is never in a hover. A prop's stands in the room details' Props section; the prop hover names the prop and no more. (from 0226) Anything else of the kind worth showing goes in the overlay editor or its panels, and a missing one is not unfinished work. (from 0115)
5. One look (`surface_window`, 1 px `outline`, SMALL `text`), after 0.5 s. Tests hold that a tooltip never repeats its control's words, count icon-only controls without one, and forbid a literal of two sentences or over 80 characters. (from 0226)

## Why
Icons need names and disabled controls need reasons; help sentences are clutter. (0226)

## Consequences
Goes with 0116 (text in the 3D scene stays small and short). Details: docs/current/ui-style.md 7.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0115 | 3 (hover cards, zone name), 4 | "No tooltip in play" and "further exceptions only on the user's word": 0226 and its amendment. |
| 0226 | 1 to 5 | Nothing. |
