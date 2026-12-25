---
id: "FEAT.436"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.436 — Sign-in and session: Play online or offline, one-step forms, outcome-named log-off
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Review page 3: keep MUME's account, the client's profile and the link between them apart, with errors and retries at
the action that caused them. Start: Play online and Play offline as two choices with short outcomes, retry and its
reason inside the online one, the other route usable when one is blocked. Loading: one calm progress line, the blocking
phase inline when it affects the chosen action, timings under Details. Login: a vertical form, the name step's
Continue, the pass phrase step's Log in, an inline error, Use the terminal visible, the real remember duration by the
checkbox. Account selection: name, level and availability in the list, rent restrictions beside the selection, one
footer action Play [name], Create character its own step; read-only while playing, saying why. Offline profiles: a
shorter list (name, role, Discovery mode), Back and Play together. Profile manager and editor: Continue in the footer,
management actions by the selected profile, the removal named for what it does with its own confirmation; identity and
appearance first. Log off: Rent and log off, Disconnect from MUME, Quit and drop equipment, Exit client for the
distinct outcomes; on a disconnect, the reason and the way back.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- The flows as on page 3, built on FIX.739 and FEAT.431; both quit confirmation steps kept.

## Validation

start screen, login dialog, account, offline and profile smokes; captures (--account, --windows); quick_gate.

## Decisions and evidence

Review page 3 (start_controller.gd, login_dialog.gd, account_screen.gd, offline_screen.gd, profile_screen.gd, avatar_picker.gd, log_off_controller.gd, loading_panel.gd).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: slice 1 (log off) branch feat/session-436-logoff
Implemented: slice 1, log off and disconnect: the log-off dialog's choices named for their outcomes (Rent and log off,
  Disconnect from MUME, Quit and drop equipment…, then Quit and drop equipment, then Quit, leaving everything: both
  quit confirmations kept); the Game menu's Quit is Exit client; every disconnect's notice on the start window ends
  with the way on ("Log in to connect again, or Play offline.").
  Slice 2, the start window (branch feat/session-436-start): Play online and Play offline as two choices, each with its
  outcome line and its button; the MMapper picker, status, Try again and the notice (why a try failed) inside Play
  online; Cancel alone in the foot while connecting; with MMapper not there, Play offline is the primary and Enter's.
Validation: log_off_smoke, disconnect_start_smoke, start_screen_smoke, offline_start_smoke, window_frame_smoke,
  login_dialog_smoke, remember_login_smoke, account_screen_smoke, account_select_smoke, account_pager_smoke,
  account_profiles_smoke, window_fit_smoke
  Slice 3, the login (branch feat/session-436-login): a vertical form, one field at a time under its label, MUME's
  words dim under the heading, the refusal inline under the field; Continue on the name step, Log in on the pass
  phrase step; Use the terminal kept; Remember me with how long it lasts beside it (MMapper's memory until it closes,
  ADR 0170). tools/hud_capture.gd --start [--mmapper=absent|present|both] takes the start window without and with
  MMapper, the login's two steps and Log off elsewhere (the coordinator's ask, for the user's look at FEAT.436).
  Slice 4, the account selection (branch feat/session-436-account): the rows hold name, level and availability
  (in the game, ready, or wait N for a rent wait MUME gave); race, profile, where, logon, rent and delete on the
  selection panel under the rows with Info, and a rent wait there; one foot action, Play [name] (the rows' own Play
  buttons went; a double click still plays); Create character… at the list's head opens its own step (the list hides);
  while playing, a line names the character in the game and says the list only shows. The window is a list (520 px,
  fitted), not 810.
  Slice 8, the login's two passwords (branch fix/login-passwords-436; the user, 2026-12-01: "mume sometimes gas
  passoerd for account and then additionally password for a char. They might be different"): the pass phrase field is
  labelled from MUME's prompt ("Account pass phrase" / "Character password"); the line beside Remember me says what
  happens with the MMapper in use (built-in: this run only; separate: its auto-login, settings and keychain). The
  other half: indemma-libs fix/login-memory-prompt 3ac2d643771b3aa56ec526445acf2f56b1463b43 (LoginMemory::noteSent()
  takes MUME's prompt text and keeps no answer to "Character password:", so the account's pass phrase stays for the
  auto-login; TestLoginMemory case; the libs' 28 tests passed in Release), and MMapper's submodule bump with its
  FrontendServer caller (TestFrontend passed, RelWithDebInfo). A Debug build of indemma-libs does not link (mumecore
  sets _GLIBCXX_DEBUG, mumetext does not): found here, not caused here.
  Slice 5, offline profiles (branch feat/session-436-offline): the rows hold name, role ("plays Idwar") and Discovery;
  race, class, the level last seen and the last play on the selection's line; Create profile… at the list's head;
  the foot [Back] [Play name]; 520 px, not 700.
  Slice 6, the profile manager (branch feat/session-436-manager): the foot holds Continue alone; New profile… at the
  list's head; Edit and Move aside… (was Delete) on a row naming the selected profile ("(playing now)" for the one
  played); the confirmation says what happens: it leaves the list, nothing is erased, the folder moves to .deleted.
  Slice 7a, the profile editor (branch feat/session-436-editor): editing shows race, sex and side as fixed words and
  ProfileStore.EDITABLE_FIELDS no longer lists them (the user, 2026-12-01); class stays editable (not answered); identity
  and body first, Appearance (portraits) next, Discovery and copies last; the form a workspace's width (fit_room()).
  Slice 7b, the preview (branch feat/session-436-preview): a 320x440 stage left of the fields (160x220 when narrow);
  pose buttons Stand, Walk, Sit, Rest, Guard, Strike, Cast; a drag turns the figure; left alone 20 s, it steps through
  the poses every 6 s. Optional later, the user to pick: face zoom, ring and name under the figure, day/night/torch light.
MMapper: https://github.com/lachupe/MMapper.git fix/login-memory-prompt e73f5f83b370603e1f2e0b21e66c50883d1a8d9c
Next action: slice 5 (offline) merged again and landed; then FEAT.437; the start-up track (ADR 0209) when the coordinator says
Blockers / unverified: no capture taken (arch's memory rules: one Godot at a time)
Start window, proxy line (branch feat/start-proxy-choice; the user, 2026-12-02: "The login dialog - remove the "A 3d
  view of the game" piece. Remove the through MMapper and play your character. Leave just selection of "mmapper" or
  "Integrated mmapper core". Like / Proxy: MMapper / Integrated / Button Play online / And below the rest"): no
  subtitle and no outcome line for Play online; the online part reads Proxy [MMapper | Integrated MMapper core], then
  Play online under it, then the status, Try again and the notice; Play offline below as before. Tests:
  start_screen_smoke (the order and the picker's words).

## Refresh 2026-12-22

All its slices are on main; what follows is FEAT.437 (in-play surfaces), also landed. Open: an independent review and the named check (tests/start_screen_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
