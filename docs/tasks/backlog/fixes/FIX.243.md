---
id: "FIX.243"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.243"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.243 — Action bar shows a 13th cell (the empty commands row) that does not fit
## Goal and scope

The user, 2026-10-17: "There is somehow 13 action slots now, one does not fit in 1920px wide screen."
FEAT.60's action bar should show twelve keyed cells (F1-F12, two rows of six) and a commands row (13-24,
no keys) only for what it holds. Paths: `src/runtime/hud/action_buttons.gd`, `src/runtime/hud/hud.gd`,
`tests/action_bar_smoke.gd`.

## Acceptance

- The keyed rows never show more than twelve cells together, whatever the saved profile holds.
- No lone empty commands-row cell stands under the full twelve; the commands row stands only while it holds
  a cell.
- The bar stands inside a 1920 and a 1280 wide window.

## Validation

`tests/action_bar_smoke.gd` (`full_bar_case`); `tools/quick_gate.sh action_bar_smoke hud_smoke quick_strip_smoke`.

## Decisions and evidence

- Cause: FEAT.60 made the commands row stand "while the twelve are full (an empty cell to start it)". Once all
  twelve held something, one empty commands-row cell appeared alone, centred under the twelve. It read as a
  13th slot that had wrapped off the row. FIX.238 was not the cause: `rebuild()` already cuts a saved list to
  the row's six places.
- Fix: the commands row stands only while it holds a cell. It is started with `#slot 13..24`, or when a
  buttons.txt button is moved in past the full twelve. The mouse way to start an empty commands row is gone
  (the lone cell was that way). If the user wants it back, it needs a form that does not look like a 13th
  slot, for example an entry in a keyed cell's picker.
- A saved keyed list longer than six (none found) shows its first six. The rest is dropped at the next save
  of that row, because a keyed row has only six places and the commands row is a separate list.
- The user's saved profiles (read only, 2026-10-17): Idwar `skills` holds 5 items and `spells` holds `[]`.
  Ennor has no `slots`. Neither holds a 13th entry. A headless probe with Idwar's slots showed 12 cells.

## Handoff / resume

Updated: 2026-10-17 (local)
Commit: see branch fix-action-bar-13-2026-10-17
Implemented: commands row visibility rule; the `after` field removed; smoke checks for the cap, a 7-item
saved list, and the fit at 1920/1280.
Validation: see the gate log in the side-session notes (fix243-gate-2026-10-17.log)
Next action: coordinator lands
Blockers / unverified: not seen on the user's screen; the fit is checked by layout rects, headless.
Proposed TODO / changelog text: FIX.243: the action bar no longer shows a lone empty commands-row cell
under the full twelve (it read as a 13th slot off the row); the commands row stands only while it holds a
command (start it with `#slot 13`).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: action_buttons.gd:82 commands row stands only while it holds a cell (the fix is on main)
