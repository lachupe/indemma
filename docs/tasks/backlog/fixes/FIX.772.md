---
id: "FIX.772"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0b2620ad8 2026-12-02"
closed: "2026-12-12"
---

# FIX.772 — UI review (Fable 2026-12-01): the high findings: confirm targets, login hint, hotkeys in service windows, guild count, log off and exit safety, character select keys
## Goal and scope

The user, 2026-12-01: "Launch a fable review on our UI & UX changes". Fable reviewed the FEAT.435-437 work from the
code on main d7d62d8a6 and the branch feat/inplay-437-cards-examine (nothing run): <storage>/ui/ui-review-fable.md, 32
findings with file:line, why and fix. This ticket holds the high ones; the medium and low ones stay in that file and are
taken with the slice that next touches their window (FEAT.437, FEAT.438) or the start-up track (ADR 0209).

High (each a reading of the code, to confirm in the test before fixing):
- **P1 profile manager** (profile_screen.gd ask_delete/delete_selected): the "Move X aside?" confirmation acts on
  whatever is selected when it is confirmed, not the profile it named; Enter still means Continue while it shows. Keep
  the slug asked about; close the confirmation when the selection changes.
- **L1 login** (login_dialog.gd:75, 88, 203): the pass phrase step says it is "not shown, kept or logged" while Remember
  me with a separate MMapper keeps it (keychain), and the box is hidden on that step. The hint from the state.
- **K1 service windows** (trade_windows.gd:43, 486-500): shop, guild, inn and Trophies take every A-Z hotkey while open,
  also in a fight. Take keys only while a field is typed in; Trophies out of the set.
- **G1 guild** (guild_window.gd:341, 390): picking a row sets the count to all sessions left, so the lit "Practise 11"
  spends them at one click. Default 1; ask before N > 1; one way to practise once, not three.
- **LO1 log off, elsewhere** (log_off_dialog.gd:22-26, 97-103): "Disconnect from MUME" does not say the character stays
  in the game and can be attacked, and it stands where a primary does. Say the consequence; Cancel the default.
- **X1 exit** (main_menu.gd:112, map_explorer.gd:1078): Exit client and the window's close quit without asking while a
  character is in the game. Route them through Log off with "Exit anyway". (One live look first.)
- **X2 the Play hold** (ADR 0209, not built): a way through for a character in danger or link-dead ("Play now anyway"),
  and one gate for all four play paths (foot Play, double click, play_now(), auto-login). A design call for the user
  before building.
- **A1 character select** (account_screen.gd:555-580, 867-878): nothing preselected, no Enter or arrows (the offline and
  profile lists have them). Preselect the last played or the only character; Enter plays.
- **P3 profile editor** (profile_screen.gd, body.add_child(problem)): why Create is greyed stands at the bottom of the
  scroll, out of sight under the 320x440 stage. Into the foot row.

## Acceptance

- Each fix as named, with a smoke check of the rule (the confirmation acts on the named profile; the service windows
  pass hotkeys while no field is typed in; the guild's count starts at 1; Exit asks while a character is in the game).

## Validation

The touched windows' smokes; quick_gate. X1 and K1 want one live look (the user's character, announced before).

## Decisions and evidence

Fable's review, 2026-12-01, <storage>/ui/ui-review-fable.md. Kept as they are, per the review: the start window's two
choices, the login's one field at a time, log off's outcome-named buttons, the character select's columns, the fixed
race/sex/side with class editable, the larger stage with poses, the services' prices on the actions, room details'
order. Proposed drops (the user to say): the guild's row Practise buttons and "Practise once", the MMapper picker on the
start face, the Copy menu for players, the preview extras, a separate inn confirmation once the price is on the button.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: P1, P3, G1, K1, L1, A1, LO1 as one or two branches; X1 after a live look; X2 with the user
Blockers / unverified: every finding read from code, none run
X2 PARKED (the coordinator, 2026-12-02, under the user's "100% stabilization only" after the morning review): Play now
  anyway is new behaviour; it waits until after stabilization, then is built with the Play hold (ADR 0209) on the
  user's condition that commands and the transcript work while the world loads.
X2 decided (the user, 2026-12-02, asked "Play now anyway: … should it offer it for a character in danger?"): "This
  might be a good idea. If we can make sure that controls and/or transcript works". So: yes, Play now anyway, on the
  condition that the commands (the command line and the movement keys) and the transcript work while the world is
  still loading; to be built with the Play hold (ADR 0209), with a test that sends a command and reads MUME's reply
  before the world is up.
P1 (branch fix/772-profile-delete): "Move X aside?" keeps the profile it named (asked_slug) and moves that one aside,
  whatever is selected by then; selecting another profile closes the question; while it asks the keyboard is on Keep it,
  so Enter keeps the profile instead of Continuing. Tests: profiles_smoke (move_aside_checks).
L1 (branch fix/772-login-words): the pass phrase step's line follows the state: unticked, "not shown, kept or logged"
  as before; Remember me on with a separate MMapper, it says MMapper keeps the login with it in its settings and the
  system keychain; with the built-in core, kept only in memory while the game runs (hint_text()). Tests:
  remember_login_smoke (both lines), login_dialog_smoke.
K1 (branch fix/772-service-keys): an open shop, guild, inn or Trophies window no longer takes the letters: they keep
  their play keys (in a fight too); only while one of the windows' search fields is typed in (typing()) do they stay
  with it. Escape still closes the window opened last. The let-through list of a few letters' actions is gone with the
  rule it patched. Tests: trade_windows_smoke (a letter goes on to its play key with the inn open).
G1 (branch fix/772-guild-count): picking a row sets Practise [N] to one (was all that was left, so one click spent
  every session); more than one session asks first on the button itself ("Spend N sessions? Press again"), a changed
  count drops the question; the separate Practise once button is gone (Practise [N] at one is it). The per-row
  Practise buttons stay as the row's quick once. Tests: trade_windows_smoke (count 1, the ask, once at one press).
LO1 (branch fix/772-logoff-words): where there is no inn, the words say Disconnect from MUME leaves the character in
  the game where it stands, where it can still be attacked; Disconnect stands left of Cancel, never where a primary
  does, and Cancel has the keyboard (the default). Tests: log_off_smoke, window_frame_smoke.
A1 (branch fix/772-account-keys): the character select preselects on a first list the character played last (the
  last profile's MUME character, ProfilesController.last_played_character()) where it is listed and not in the game,
  else the only one that can be played; a selection whose character leaves the list is dropped, not replaced. Enter
  plays the selected character, Up and Down choose a row, as the offline and profile lists do. Tests:
  account_select_smoke (Down), account_screen_smoke, account_profiles_smoke, account_pager_smoke.
P3 (branch fix/772-create-reason): why Create (or Save) is greyed now stands in the creation view's foot, right next to
  Back and Create, always in sight, instead of at the bottom of the scroll under the 320x440 stage. Tests:
  profiles_smoke (the line in the foot, left of the buttons), window_frame_smoke.

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Profiles: "Move X aside?" moves the profile it named even if you select another; Enter keeps it.
- Login: the pass phrase line says where Remember me keeps the login (MMapper and the keychain, or memory only with the built-in core).
- Shop, guild, inn, Trophies open: your play keys still work; only typing in a search field takes letters.
- Guild: picking a skill sets Practise to one session; more than one asks "Spend N sessions? Press again".
- Log off where there is no inn: the words say the character stays in the game and can be attacked; Cancel is the default.
- Character select: your last played character is preselected; Enter plays it, Up and Down choose.
- Profile creation: why Create is greyed shows right beside Create.

Still open: X1 (after a live look) and X2 (Play now anyway, parked until after stabilization).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: landed 0b2620ad8 2026-12-02; only X1/X2 left open
