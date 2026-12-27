---
id: "FEAT.830"
kind: "feature"
status: "open"
priority: "P3"
track: "UX & UI track"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Move the minimap beneath Room Info, restore hidden controls in the UI and verify client data commands match the notifications panel"}
topic_plan: "self"
fast_check: "hud_corners_smoke and window_frame_smoke check reserved space and recovery"
deep_check: "Switch text sides, expand Log, vary Room Info and restart with a smaller screen and pinned Communications. Supply two notifications, read, update one and clear."
---

# FEAT.830 — Customize HUD layout, window styles and client access to window data
## Goal and scope

UX & UI track, user review 2026-12-27. Low priority. “move minimap below room info”, “sticky, like the player wanted for communications tab”, “we also have this pairs of auto growing windows, log and room info”.

Further request, same review. “set window style - auto resize, dark shadow or concrete, with borders or without, with title and cross or without” and “Accessory of windows, accessibility via built in client”.

Review movable game windows, dialogs and HUD panels. Extend the existing shared placement system. Preserve ADR 0491 protected controls, minimum sizes and saved positions. WindowFrame owns ui.window_rect and Hud owns hud.dialog_area. Independent of the Log gear work.

User clarification, 2026-12-27. “give it data (like notifications panel in the right lower corner, which should be part of this movable, resizable thing)
read data, update data. clear etc.
No need to add commands for resizing, moving and such.” Also “May be need commands to pop it up and show and then also hide”.

## Acceptance

- In Combined mode put the minimap below Room Info. Exercise both left and right text placement. Map controls follow it and stay usable.
- Long room descriptions and a growing or expanded Log share space with the map. Shorten the room again. Verify readable content, command entry and action bars throughout, without panels covering each other.
- Integrate the Communications pin from FEAT.828 (already in progress under Hardening). Reuse its saved position, size, transparency and focus behaviour. Opening and closing unrelated windows keeps it available without taking command focus. Unpin and close normally.
- Let players choose automatic or manual sizing, dark shadow or concrete background, borders on or off, and title with close cross shown or hidden per applicable window.
- Include the lower-right notifications panel in the movable, resizable windows. Keep layout and styling operations in the UI. Provide a UI route to restore hidden title and close controls.
- Built-in client commands can supply, read, update and clear window data. Exercise the notifications panel end to end. A targeted update changes the displayed data and readback together. Clearing it leaves other windows alone. No commands for moving, resizing or styling windows.
- Consider show, pop up and hide commands separately as optional visibility controls. Hiding should preserve data until cleared.
- Keep current defaults for existing players. Save customized settings and recover from a smaller screen.

## Validation

Extend tests/hud_corners_smoke.gd and tests/window_frame_smoke.gd. Exercise short and long rooms, expanded Log, both text sides, pinning and titleless recovery at 1280 × 800 and a larger size. Verify after restart. Run a client scenario with two notifications, read both, update one, read again, clear and confirm the panel and readback agree.

## Decisions and evidence

Codex proposals for refinement include docking, separate layouts per mode and a reset action. The user scoped built-in access to data operations with optional visibility commands. Command syntax remains open. Room Info currently grows to the Log boundary. The Log can expand to its own limit. Hud.layout currently positions Communications directly.

## Handoff / resume

2026-12-27. Backlog only. No layout implementation or testing requested yet.
