# 0593 — The lookup window opens beside the right column like Communications, without overlapping it
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: hud, windows, layout   Tickets: FEAT.895, FEAT.877

## Evidence
The user, 2026-12-29, after reviewing the two placement options in `storage/topics/ux-ui/corner-1229/1-lookup-window-place.png`:
> "Open the wndow to the right, where communication window also opens up"

## Context
ADR 0433 clause 4 placed `SkillIntelWindow` between the Log and the stat corner at 3/4 of the Log's width and height. After the toolbox column (`SideColumn`) moved the lookup buttons to the right edge (FEAT.832, FEAT.877), opening the window in the bottom middle left it away from the buttons and crowded the centre view, while the Whois `PromptField` overlapped its title.

## Decision
1. `SkillIntelWindow` opens by default in the lower-right corner beside the toolbox column (`Hud.corner_region(WindowPlace.CORNER_LEAST)`), matching `CommsDrawer`.
2. When `CommsDrawer` is open and intersects that corner, `SkillIntelWindow` shifts beside it (left of `CommsDrawer` when horizontal room fits, otherwise above it) so the two windows do not overlap; closing `CommsDrawer` returns it to the corner.
3. `PromptField` lifts above `SkillIntelWindow` whenever its default centred position would overlap `SkillIntelWindow`.
4. All other clauses of ADR 0433 stay unchanged: `SkillIntelWindow` remains one background window fed by `data/ui/info_commands.json`, in the Log's canvas layer below pop-ups, closed by Escape, never taking keyboard focus, and hidden while a full-screen Transcript covers the screen.

## Why
Opening beside the buttons keeps the window next to where the player clicked and keeps the centre of the viewport clear.

## Consequences
Revises ADR 0433 clause 4 in part (default position only). `SkillIntelWindow.LOG_SHARE` is removed. `Hud.layout()` places `WindowPlace` windows before `place_text_overlays()` so `CommsDrawer`'s final rect is known before positioning `SkillIntelWindow` and `PromptField`. `docs/current/hud-and-input.md` and `docs/current/session-and-protocol.md` describe the new corner placement.

## Sources
FEAT.895, FEAT.877, ADR 0433.
