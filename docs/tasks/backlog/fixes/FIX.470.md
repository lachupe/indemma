---
id: "FIX.470"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.470 — Account (crown) icon sends account but no window opens
## Goal and scope

In the game the Account button sends MUME's own `account` (the user, 2026-10-16); MUME prints the account's character table and MMapper publishes it as MMapper.Account.Chars (AccountLinesTracker reads that table in any state), but the Characters window only showed while MUME was at its account menu, so nothing opened. In the game the menu's commands (play, info, list, create) are not MUME commands. Evidence: `storage-notes/live-checks-2026-11-12/07-account.png` (arch).
Files: src/runtime/hud/account_screen.gd, tests/account_screen_smoke.gd.

## Acceptance

- In the game the Account button sends `account` and opens the Characters window read only: the same rows, no Play/Info/sorts/Create, a Refresh that sends `account` again and the line "Rent or quit to play another character."
- An `account` typed by hand opens nothing; at the account menu the window is its full self again.

## Validation

tests/account_screen_smoke.gd (in the game: window up, rows without Play, Refresh sends `account`; a hand-typed reply opens nothing). Live: not re-checked (no live tests in this package).

## Decisions and evidence

Decided by Fable, 2026-11-12: in play the icon sends `account` and opens the same Characters window in a read-only mode from MMapper.Account.Chars (same frame and columns); Play, Info, the sorts and Create are hidden, not greyed; the foot holds one Refresh that sends `account`; a dim line "Rent or quit to play another character."; until the table arrives "Reading the account…"; it never opens by itself on a hand-typed `account`; it becomes the full window when MUME reaches the account menu.
Live re-check 2026-11-12 (arch `storage-notes/live-recheck-2026-11-12/18-characters-window-redacted.png`): content right,
but at 1280x800 the read-only window ran off the right edge (× and Refresh off-screen, Delete cut) beside the room card
at its default width (515). Fixed on feat/hud-corner-grounds: read only it drops the Play column's head and its 810 px
floor, and Race is 116 wide (clipped), so it is as wide as its columns (about 730) and fits the 741 px beside the card;
tests/window_region_smoke.gd checks it whole on the screen at 1280x800 and 1920x1080.

## Handoff / resume

Updated: 2026-11-12, ThinkPad live-windows worker
Commit: branch fix/live-windows-1112
Implemented: see Acceptance
Validation: quick_gate + handover_check on arch (see the PLEASE LAND line)
Next action: land; next live check confirms it in the game
Blockers / unverified: no live re-check (no live tests in this package)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: d1bf00c6b (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: d1bf00c6b (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Landed d1bf00c6b (2026-11-12): account_screen read-only window; only a live check of the HUD link status is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed d1bf00c6b (2026-11-12); account_screen read-only window; only live check left.
