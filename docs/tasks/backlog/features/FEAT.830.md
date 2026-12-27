---
id: "FEAT.830"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Move the minimap beneath Room Info and recover a titleless window through the client while Communications stays pinned"}
topic_plan: "self"
fast_check: "hud_corners_smoke and window_frame_smoke check reserved space and recovery"
deep_check: "Switch text sides, expand Log, vary Room Info and restart with a smaller screen and pinned Communications"
---

# FEAT.830 — Customize Combined mode layout and pin Communications
## Goal and scope

UX & UI track, user review 2026-12-27. Low priority. “move minimap below room info”, “sticky, like the player wanted for communications tab”, “we also have this pairs of auto growing windows, log and room info”.

Further request, same review. “set window style - auto resize, dark shadow or concrete, with borders or without, with title and cross or without” and “Accessory of windows, accessibility via built in client”.

Review movable game windows, dialogs and HUD panels. Extend the existing shared placement system. Preserve ADR 0491 protected controls, minimum sizes and saved positions. WindowFrame owns ui.window_rect and Hud owns hud.dialog_area. Independent of the Log gear work.

## Acceptance

- In Combined mode put the minimap below Room Info. Exercise both left and right text placement. Map controls follow it and stay usable.
- Long room descriptions and a growing or expanded Log share space with the map. Shorten the room again. Verify readable content, command entry and action bars throughout, without panels covering each other.
- Pin Communications during play. Opening and closing unrelated windows keeps it available without taking command focus. Unpin and close normally.
- Let players choose automatic or manual sizing, dark shadow or concrete background, borders on or off, and title with close cross shown or hidden per applicable window.
- Keep window access and recovery available through the built-in client even with title and cross hidden. Verify a player can restore the controls without editing files.
- Keep current defaults for existing players. Save customized settings and recover from a smaller screen.

## Validation

Extend tests/hud_corners_smoke.gd and tests/window_frame_smoke.gd. Exercise short and long rooms, expanded Log, both text sides, pinning and titleless recovery at 1280 × 800 and a larger size. Verify after restart.

## Decisions and evidence

Codex proposals for refinement include docking, separate layouts per mode and a reset action. Confirm the scope of built-in access before implementation. Room Info currently grows to the Log boundary. The Log can expand to its own limit. Hud.layout currently positions Communications directly.

## Handoff / resume

2026-12-27. Backlog only. No layout implementation or testing requested yet.
