---
id: "FEAT.385"
kind: "feature"
status: "done"
priority: "P2"
area: "ui/view"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.385 — Room grid: three modes, off / full / soft (soft only over playable rooms, fainter)
## Goal and scope

The user, 2026-11-28: "The 'show grid' should have alternating modes. off, full (as now) and soft. Soft should only cover
actual playable rooms, it should be a bit softer visually, not as strongly visible."

- The room grid (FEAT.372: Settings > Interface > Room grid, the grid icon left of the magnifier, `MapWindow.toggle_grid()`)
  gets three modes. Each press of the icon (and the `room_grid` action/command) steps through them: off -> full -> soft -> off.
- **Full**: exactly today's grid.
- **Soft**: drawn only on the cells of real, playable rooms (cells that hold a room of the map, not the empty land between them
  or the fill around places). Its lines are fainter (lower alpha, thinner or blended into the ground) so that it reads as a hint,
  not a net over the land.
- The setting is saved as one word (`off` / `full` / `soft`). An old saved on/off value maps on -> full, off -> off.
- The icon shows the mode: lit for full, half-lit (or a softer glyph) for soft, unlit for off. The Interface row becomes a
  three-way choice.
- With FEAT.365 (every key a binding to a command): the mode change is one built-in command (e.g. `#grid` cycling, or `#grid
  soft|full|off`), registered with its group and label; the icon and the menu call it.

## Acceptance

- Off, full and soft cycle from the icon, the menu and the command, and the choice survives a restart.
- Full looks exactly as before this ticket.
- Soft shows lines only over playable rooms' cells, visibly fainter than full; nothing on empty land, water or fill.
- The old saved on/off value is read correctly.

## Validation

Unit test of the mode cycling and the old-value mapping; menu_smoke / hud_smoke updated; plain quick_gate. Off-screen
pictures of one town and one open-land place in full and soft, for the user to judge the softness.

## Decisions and evidence

- Order of the cycle is the user's: off, full, soft.
- "Playable rooms" = cells that hold a room of the map (the catalogue), whether drawn in place or as a miniature's own frame.

## Handoff / resume

Updated: 2026-11-28 Europe/Berlin
Commit: feat/385-grid-modes
Implemented: `MapWindow.grid_mode` (off/full/soft, GRID_MODES) with `toggle_grid()` stepping and `set_grid_mode()`; the land
shader's soft mode reads `room_mask` at the cell's middle (any level, tile or view) and draws at 0.26 instead of 0.55; the
horizon tiles (rooms already) and the room guides (RoomExits) only fainter. The icon is half lit in soft; Settings > Interface
keeps the Room grid tick (steps) and gets Room grid mode (Off/Full/Soft). Saved as `room_grid` in map-loader.json (an old
bool reads as full/off). `#grid MODE` in the capture console, `@grid` in verify_capture.sh. Wired the FEAT.372 way (FEAT.365
not there yet).
Validation: menu_smoke (cycle from icon, item, key; mode rows; saved value; old-value mapping), map_smoke, key_map_smoke,
hud_smoke on arch; off-screen pictures on arch (storage/tmp/grid-shots, grid-shots2): Bree and the Great East Road (6244),
full vs soft; quick_gate at landing.
Next action: the user judges the softness.
Blockers / unverified: in Bree (a miniature) the land under the town draws no grid in either mode, only the room guides.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 7c0a5edc4 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-28: 7c0a5edc4 (old history, came over with the import aed458f614 of 2026-12-01). `GRID_MODES` stands in src/runtime/world/map_window.gd. Open: an independent review and the named check (tests/menu_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
