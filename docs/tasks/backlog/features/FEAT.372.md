---
id: "FEAT.372"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.372 — Room grid: out of the Developer menu, an icon on top of the minimap
## Goal and scope

The user, 2026-11-27: "move show grid out of developers menu, actually also place it as icon on top of minimap, next to
other icons here." The room grid leaves Developer for Settings > Interface (the View section, with See-through walls and
Exit lines, available without the developer switch), and a toggle icon stands in the top-right corner row (EdgeMenu: the
magnifier and the game-menu button) showing on/off. One action: menu item `view.grid`, the icon and the `room_grid`
action all call `MapWindow.toggle_grid()`; the key row `room_grid` moves to group view, still unbound. Paths:
src/runtime/app/main_menu.gd, src/runtime/hud/edge_menu.gd, src/runtime/hud/key_map.gd, tests/menu_smoke.gd. Not here:
the key-table-to-commands effort (FEAT.364-371).

## Acceptance

- Developer menu no longer holds Room grid; Settings > Interface > Room grid does, with the switch off.
- A grid icon left of the magnifier in the corner row; lit while the grid is on; a click toggles the same state.
- Icon, menu item and `room_grid` action leave the same state; key row group is view, keys unchanged (none).

## Validation

`tests/menu_smoke.gd` (trees, the rule), `tests/hud_smoke.gd`, `tests/key_map_smoke.gd`; `tools/quick_gate.sh` on arch.

## Decisions and evidence

Icon: no grid asset exists; the corner buttons are drawn glyphs (EdgeMenu.GlyphButton), so a drawn hash glyph is added in
the same style (accent while on). No tooltip or key text, per the play-tooltip decision.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 3e3732f52 (2026-11-27) names it; nothing reopened it (ticket cleanup 2026-12-01)
