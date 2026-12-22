# 0344 — The HUD keeps room awareness visible while dialogs are open
Status: superseded by 0491
Date: 2026-12-12   Decided by: the user
Tags: hud, ui, settings

## The user's words

> Enforce MUME-Safe Dialog Bounds & Group Alignment: full_dialog_region() / settings_region() never cover Avatar + Room Info + Log on the left or the bottom Action/Stats bars ("you are never safe" rule: arrivals and departures stay visible before combat). Group frames grow to the right of Avatar so Room Info keeps full downward auto-grow space.

## Decision

- The HUD owns one window area. It begins to the right of the visible Avatar, Room Info, Log and open left panels, and ends above the action and Stats bars. Dialogs may cover the minimap. Inventory and the character sheet fill the available sheet area.
- Group frames begin to the right of the Avatar and Room Info. Room Info can grow downward into the space above the Log. Its frameless ground uses the extent of the visible room content.
- The prompt starts with the room light glyph from `WeatherState` and the clickable mode letters. The gear at the right opens the dedicated Log & Transcript settings dialog.
- The Stats panel starts with the current target and door. The target button cycles targets. The door button opens the door actions, including the control to cycle doors. Stat peek replaces the Stats rows while held.
- The minimap has a bottom-left resize grip. Its top-right corner stays anchored between the Menu and Stats. The selected size is a character preference and is constrained by the space available on the current viewport.

## Why

Arrivals and departures remain visible even before combat begins. The group and selection controls have defined spaces so they can coexist with the room and combat information.

## Consequences

Supersedes ADR 0235 and retains its shared window area and minimap overlap. The protected left and bottom HUD blocks now bound that area, and the prompt gear and menu shortcuts share the dedicated Log & Transcript dialog.

## Sources

Track 2 of the UX & UI master specification and the locked HUD plates dated 2026-12-12. Covered by `hud_track2_smoke.gd`, `hud_corners_smoke.gd`, `log_settings_smoke.gd` and `door_row_smoke.gd`.
