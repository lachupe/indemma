# 0491 — Windows keep the player's room and controls in view, fit their content, move and resize, and use one type step over the HUD at one UI scale
Status: accepted, revised in part by 0571, 0622
Date: 2026-12-21 (merge; the decisions date from 2026-11-30 to 2026-12-19)   Decided by: the user; the type step and the scale by an adviser, confirmed by the user 2026-12-03
Tags: hud, ui, windows, layout, settings, room-info   Tickets: FEAT.431, FEAT.475, FIX.918, FEAT.684, FEAT.27, FIX.1146
Replaces: 0195, 0224, 0225, 0319, 0344, 0394, 0435

## Evidence
- 2026-12-03: "Char seletion screen uses too big font imho".
- 2026-12-12: "never cover Avatar + Room Info + Log on the left or the bottom Action/Stats bars ("you are never safe" rule: arrivals and departures stay visible before combat)."
- 2026-12-16, on Room Info's width: "width default setting, allow the user to drag it as he wants".
- 2026-12-19: "Lets make all dialog windows used in game (at least the main playable time) resizable (from certain min size) and movable."

## Decision
**The area**
1. The HUD owns one window area. It begins right of the visible Avatar, Room Info, Log and open left panels and ends above the action and Stats bars. Dialogs may cover the minimap. Inventory and the character sheet fill the area. (from 0344) For `SettingsWindow` and `KeymapOverlay`, ADR 0622 revises the left and bottom extent to start at the Avatar edge and extend to the bottom action-bar margin.
2. Group frames begin right of the Avatar and Room Info. Room Info can grow down into the space above the Log; its frameless ground takes the extent of the visible room content. (from 0344)
3. Room Info's default width is the 80-character prose width capped at the log column's width. The user drags it to any width, and a dragged width is kept. A card at least 80 characters wide shows one line per list row; a narrower one wraps. (from 0394)

**Fit**

4. Start and service windows keep their sections and actions inside the window at the minimum logical layout size. The profile editor keeps the preview, Appearance, identity, Discovery, the copy options when creating, and the footer in view, the preview sharing the column's height; its columns stack when their combined least width does not fit beside the preview; portraits use previous and next controls. Variable-length data (a roster, a shop's stock, a MUME reply) may scroll inside its own pane. (from 0319)

**Move and resize**

5. Every game window (each popup `WindowPlace` places, the group window, Settings, the log's settings, the loot dialog, Room Details, Field Intel) moves by its title or free background and resizes from its right edge, bottom edge and bottom-right corner. (from 0435)
6. A window never shrinks below 240 x 140 or below what its content needs at that size; scroll bodies shrink first. (from 0435)
7. Place and size are kept per window for the next start; a kept place outside a smaller screen is brought inside. A double-click on free background forgets it. One owner applies the kept place; no window has its own drag or size code. Cards tied to a point, the room card and the log are not windows here. (from 0435)

**Type and scale**

8. Windows use a larger type scale than the in-play HUD: windows are read, the HUD is glanced at. (from 0195) The step is one: TINY 10 to 11, SMALL 11 to 12, BODY 12 to 13, TITLE 14, a window's title 16, HERO 20. A list or table row is SMALL in every column, never BODY; emphasis in a row is colour and weight. Window controls keep a 28 px target. (from 0224) The HUD keeps TINY 10, SMALL 11, BODY 12, TITLE 14 and a 24 px floor. One place applies the map; window code names the HUD's sizes. (from 0195)
9. One owner sets one UI scale for everything; nothing else scales the interface. Setting (View, Interface, UI scale): Auto (default), 85, 100, 115, 130, 150 %, applied at once and at every resize. Auto is `1 + 0.5 * (stretch - 1)` rounded down to 5 % (1080 px 115 %, 1440 px 140 %, 2160 px 185 %). No setting passes the stretch of the 1280 x 800 design size; below it the stretch shrinks the interface. (from 0225)

**The panels round the area**

10. The prompt starts with the room light glyph and the clickable mode letters; the gear at its right and the menu shortcuts open the one Log & Transcript settings dialog. (from 0344) The gear clause is replaced by ADR 0571.
11. The Stats panel starts with the current target and door. The target button cycles targets; the door button opens the door actions, including the control to cycle doors. Stat peek replaces the Stats rows while held. (from 0344)
12. The minimap has a bottom-left resize grip; its top-right corner stays anchored between the Menu and Stats. The size is a character preference held to the space on the viewport. (from 0344)

## Why
Arrivals and departures stay visible even before combat begins. (0344) The interface grows with a larger screen but not as fast as the screen. (0225)

## Consequences
- The numbers stand in docs/current/ui-style.md 1 and 2.
- Open: a dragged Room Info width was clamped to 0.45 of the screen; whether that stays under "drag as he wants" was raised on the board, 2026-12-16. (0394)

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0195 | 8 (the split, one applying place, HUD sizes) | 18 / 14 / 13 / 12: 0224. |
| 0224 | 8 | Nothing. |
| 0225 | 9 | Nothing. |
| 0319 | 4 | Its test note. |
| 0344 | 1, 2, 10, 11, 12 | Nothing. It already replaced 0235, 0194 and 0016, whose archive entries now point here. |
| 0394 | 3, Consequences | The FEAT.27 clause it revised: done. |
| 0435 | 5, 6, 7 | The offsets it replaced: done. |
