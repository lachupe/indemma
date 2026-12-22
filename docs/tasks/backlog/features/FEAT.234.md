---
id: "FEAT.234"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.234 — One window frame: 16 px title, one x, margin 12
## Goal and scope

Window chrome differs: titles are 18 px (shop, inn, skills, sheet pages), 16 (Settings, Log off) and 11 (room details); close is a "Close" button, a tiny "x" (about 8 px in Settings) or a 10 px "x" (room details); the sheet has tabs and then an inner title and Close per page. One `HudStyle.window_head()`: title 16 px, "x" in a 24x24 hit area, margin 12; `setup_button()` copies (8 files) go.
Files: hud_style.gd (new `window_head()`, `window_button()`), the 16 windows, sheet_host.gd, inventory_window.gd, character_sheet_window.gd, room_details_window.gd.
Depends on T3 (FEAT.233) in order. Overlaps FIX.363 (shop footer), FEAT.58 (details head).

## Acceptance

- Every window has a 16 px title, one "x" at the head's right, margin 12; no "Close" text button.
- The sheet shows tabs and one "x", no inner title.
- The `setup_button` copies are gone.

## Validation

A rule test over the window list (head built by `window_head()`); shots of every window; a live check per docs/manual/live-play.md (branch docs/live-play-manual).

Source: Fable UI/UX review 2026-11-12, T4. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. "×" only where dismiss means "close, back to what is under it". Every window builds its head with
   `HudStyle.window_head()`; no "×": start screen (Cancel is navigation), offline screen (Back), login (Use the
   terminal names a consequence), the profile editor steps (Back/Cancel); the one-line prompt has no head. Account
   and the profile list get the "×". Graphics, Log settings and Keys embedded as Settings tabs have no head of their own.
2. The sheet is one framed window: the tab row on the window ground in the title's place, then the shown page's head
   actions (Refresh, Room (n)), then the "×"; the pages drop their ground, title and Close (give mode keeps its
   "Give to …" heading inside the inventory page).
3. Room details: title 16 like every window; Pin/Copy/JSON stay bare head actions at SMALL 11 in 24 px targets.
4. Examine popup, mob panel and zone card stay cards (TITLE 14 head) and only get the shared "×" (`HudStyle.close_button()`).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-2 worker, branch fix/ui-package-2)
Commit: fix/ui-package-2 (one squashed commit with FEAT.234, FIX.452, FEAT.239)
Implemented: see the commit message and the Decisions above; shots before/after in storage-notes/ui-package-2-2026-11-12/
Validation: tests/window_frame_smoke.gd, tests/hud_targets_smoke.gd, tests/test_hud_window_rules.py; quick_gate + handover_check on arch
Next action: land; morning live check by the user (docs/manual/live-play.md)
Blockers / unverified: no live check (user asleep)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 761cd010c and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
