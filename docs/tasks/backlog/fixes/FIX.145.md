---
id: "FIX.145"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.145"
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-22: Code on main: AccountScreen.MENU_WORDS = menu, rented, quit (account_screen.gd:79); account_screen_smoke pins rented and quit showing the window."
verified_before: "2026-12-02"
---

# FIX.145 — Character select does not come up after a rent
## Goal and scope

After the character rents, MUME is at its account menu, but the client's character select (AccountScreen) does
not open. `AccountScreen.update_visible()` (src/*/account_screen.gd) shows the window only while Session.State
`game` is "menu", and MMapper keeps `game` "rented" at the menu that follows a rent (the spec's Session.State
`game`, docs/specs/mmapper_frontend_protocol_spec.md). Other controllers already treat "rented", "quit" and
"menu" alike as "at the account menu" (session_controller.gd, start_controller.gd, log_off_controller.gd).

Owned paths: the AccountScreen script and its smoke test. MMapper's `game` values are its contract; do not change
MMapper for this.

## Acceptance

- After a rent ("rented") or a quit ("quit") with the link up, the character select comes up, as it does for
  "menu"; Escape/Close still dismisses it until MUME is at its menu again, and Game > Characters… reopens it.
- While "playing" (or disconnected) it stays hidden.
- A smoke check pins "rented" and "quit" showing the window.

## Validation

The AccountScreen's smoke test (or a new focused one) headless via run.sh, then
`tools/quick_gate.sh <that_smoke>`. Live: rent in a session and see the select come up.

## Decisions and evidence

Found 2026-10-13 while checking FIX.141 (claude/log-climb-fixes, b216fc36); recorded in FIX.141's triage.

## Handoff / resume

Updated: 2026-10-13 Europe/Berlin
Branch: opencode/fix-145 (worktree /home/db/mume/indemma-fix145)
Commit: 7197e459 (the change and its checks) and the commit after it (this record naming that one), both on
opencode/fix-145
Implemented: `MENU_WORDS: Array[String] = ["menu", "rented", "quit"]` in src/runtime/hud/account_screen.gd, the three words
MMapper.Session.State's `game` uses while MUME waits at its account menu with the session up. `update_visible()`
shows the window for any of them (not "playing", not "unknown", not ""); `on_session_state()` re-arms a dismissed
window and asks for its `list` again when `game` comes into one of them from outside (playing -> rented included),
and `on_package()`'s Char.Name/Room.Info arm, which MUME's own word that a character is in the game, now covers
the rented and quit menus too. Nothing in MMapper was touched.

Validation: `./run.sh --headless --script tests/account_screen_smoke.gd` green (43 checks, exit 0); the checks for
FIX.145 in it -- a rent shows the window with the rows it has and no second `list`, Escape puts it away at the
rented menu, playing -> rented brings it back after the dismissal (`dismissed` reset), a quit keeps it up, and
playing hides it. Gate: `tools/quick_gate.sh account_screen_smoke` → "quick_gate: PASSED in 115 s; logs in
/tmp/indemma-gate-88703" (scripts_compile_smoke, architecture_smoke, account_screen_smoke, overlay_source_smoke 4 of
4; python 4 modules).
Not verified: a live rent. The checks are synthetic (Session.State and MMapper.Account fed by hand); nobody has
rented a character against a live session yet, and the modern MUME lines MMapper reads the rent from are the
spec's own (the powwow logs predate the account menu's return after a rent).
Next action: land the branch (integrator), then rent live: the character select should come up by itself at
MUME's account menu after the rent line.
Blockers / unverified: the live rent above. Also unseen: whether MUME prints anything that MMapper reads as a
`menu` word in between (a "rented" that later becomes "menu"), which the widened condition shows either way.
Proposed TODO / changelog text: The character select opens after a rent or quit, not only at "menu".

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: AccountScreen.MENU_WORDS (main_menu.gd/account_screen) pins rented and quit; shots verified 2026-11-22.
