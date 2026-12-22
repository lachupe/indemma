---
id: "FIX.776"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bc015aba6 2026-12-02"
closed: "2026-12-12"
---

# FIX.776 — UI review (Fable 2026-12-01): the medium and low findings, one place: start window, login, log off, character select, profiles, services, room details, cards
## Goal and scope

The user, 2026-12-01: "Put 23 medium ones in one ticket" (the review's findings below high: 14 medium, 11 low, 25 in
all). Fable's UI review of 2026-12-01 (<storage>/ui/ui-review-fable.md: each finding with file:line, why and the fix
in full; read from code on main d7d62d8a6 and feat/inplay-437-cards-examine, nothing run). The high ones are FIX.772.
Take each with the slice that next touches its window, or in small bundles by window; none needs a bake.

Medium
- **S1 start window** (start_screen.gd:36, 63): titled "MUME", no way to leave. Title "Indemma", subtitle "A 3D client
  for MUME."; a plain Exit in the foot (until the logo screen of ADR 0209 takes over).
- **S2 start window** (start_screen.gd:92-104, 139-152): the disconnect notice sits low in the online box and can
  contradict the status. One line under the head with the time; the status short.
- **L2 login** (login_dialog.gd:137-141, 279, 317-318): no way back from the pass phrase step; "Waiting for MUME…" never
  gives up. "Different name" on that step, the name shown above the field; after ~10 s "No answer from MUME yet." with
  the button again or a Cancel.
- **LO2 log off** (log_off_dialog.gd:104-121): the two quit confirmations keep the button in one place, so a double click
  goes through both. Cancel the focused default; ignore the quit button ~400 ms after each step; say where things go.
- **A2 character select** (account_screen.gd:121, 603-609, 836-842): a rent wait ("wait 5 min") never counts down or
  clears. Keep the deadline, show the time left, drop it when it passes or a play succeeds.
- **A3 character select** (account_screen.gd:264-289, 395-403, 796-827): Create's step leaves list debris and its error
  under the foot. One page at a time; the problem under the field; buttons through window_foot.
- **P2 profile manager**: "Move aside…" styled as danger though reversible; the confirmation names ".deleted". Plain
  role; "Nothing is erased."; a "Removed profiles…" entry with Restore; the folder name only for developers.
- **P4 profile editor**: the Body row shows a model's file name; the pose buttons have no current mark. "Body 2 of 5";
  poses as toggles in one group, the shown one pressed (the cycle too); narrow, a "Pose: Stand < >" stepper.
- **P5 profile editor**: Cancel and Escape drop every change silently; a wrongly fixed race has no correction path. Ask
  once when something changed; where MUME's observed race or sex differs, "MUME says Orc: [Use MUME's]".
- **P7 portrait picker** (avatar_picker.gd): "HUD portrait", a fixed five-column grid, a scroll inside the scroll.
  "Portrait"; a flow with no scroll of its own; Use silhouette as the first tile; the picked tile on the accent ground.
- **I1 inn and log off** (inn_dialog.gd:21-33, 102, 120, 148; log_off_dialog.gd:66-80): one act, two flows and two words
  ("Kept back" / "Confiscated"); "Offer" is MUME's verb. One flow: ask the price on opening, the price on the button,
  "Confiscated" in both, the same confirmation rule.
- **SH1 shop** (shop_window.gd:750-753, 786-796, 1021-1026): Offer and Sell twin tiny buttons; a single sale unconfirmed;
  the total never meets the purse. Sell only once an offer is known ("offered 1s 36c [Sell]"), else "Ask price"; the
  total in warning past the purse; the purse's age in words.
- **R1 room details** (room_details_window.gd:190-206, 259-265, 303-311): Copy is a menu with one live item and a greyed
  "(developers)" one; Pin explains itself only by tooltip. Without the Developer menu a plain Copy button ("Copied");
  "Pin room" / "Unpin", and while pinned elsewhere a dim "Pinned: not the room you are in. [Show current room]".
- **T1 thing card** (thing_card.gd lead_verb(), fill()): the lit primary is plain Examine on most cards and forces a
  row. Light it only for a role or container verb; otherwise Examine first with no primary and no forced break.

Low
- **S3 start window** (start_screen.gd:75-85, 156-161): the MMapper picker stands between choice and status, in internal
  words ("build it"). Fold it under "Connection" or into Settings; player words only.
- **L3 login** (login_dialog.gd:111, 166, 308): the label and placeholder disagree; "MUME asks: Account pass phrase:"
  doubles the colon; "Wrong password." under a pass phrase field. Drop the placeholder, strip MUME's colon, the field's
  own word.
- **A4 character select** (account_screen.gd:56-58, 386-389, 450-470): Refresh inside "List by", MUME's raw sort words,
  rows wider than the compact width. One "Order:" picker, Refresh a head action, Name the expanding column.
- **A5 lists** (account_screen.gd:246, 619-627; offline_screen.gd:189): colour literals and three selection looks. One
  HudStyle row builder for the account, offline and profile lists.
- **O1 offline profiles** (offline_screen.gd:23, 34, 37, 119, 146-149): "plays Idwar" beside Idwar; Discovery reads as a
  switch; the header over an empty list. Role = the character's name only when it differs, else race and class; the
  mode in words; no header when empty.
- **P6 profiles**: "New profile…" / "Create profile…" / "Continue" for one act. "New profile…" to open, "Create profile"
  to commit, the manager's primary "Use Idwar"; one row builder for both lists.
- **SK1 skills and trophies** (skills_window.gd:59, 100, 310-313, 331; trophies_window.gd:19, 126): a fixed 420 px tree,
  tooltips in a play window, three names for Refresh. A scroll body; help on the details panel; one Refresh rule.
- **R2 room details** (room_details_window.gd:52-70, 397-423): "for developers" and five naming styles for sections.
  "Developer data"; sentence-case nouns ("People here", "Services", "Terrain"); the arrow in a fixed slot; remember the
  open folds across runs.
- **E1 examine** (examine_popup.gd stack(), build_actions()): stacked, the verbs come last. When stacked, the actions as
  a flow right under the condition lines; the special buttons' hints through KeyHints, not a tooltip.
- **C1 confirmations** (log_off_dialog.gd:57-58; inn_dialog.gd:24, 33, 148; shop_window.gd:101-109; profile_screen.gd;
  account_screen.gd:276): four "no" words (Cancel, Keep, Keep it, Not now) and uneven ellipses. One word for dismissing
  a confirmation; "…" on every button that opens a further step.
- **C2 fit** (start_screen.gd:27, login_dialog.gd:36, 147, log_off_dialog.gd:18, offline_screen.gd:22, inn_dialog.gd):
  windows without fit_room and fixed inner widths. The account screen's two-line fit_room(); no fixed label widths;
  window_foot wraps its destructive button when the foot is wider than the window.

## Acceptance

- Each finding fixed as named or answered with a reason in this record; the touched windows' smokes check the rule (no
  pictures, no wording asserts beyond what a rule needs).

## Validation

The touched windows' smokes; window_fit_smoke and window_region_smoke for C2, A4, SK1, P7; quick_gate per branch.

## Decisions and evidence

<storage>/ui/ui-review-fable.md (the fixes in full). T1 and P4 revise what FEAT.437 slice 2 and FEAT.436 slice 7b built
the same day; R1 revises slice 1's Copy menu.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: take each with the next slice touching its window, or in bundles by window after FIX.772
Blockers / unverified: every finding read from code, none run
LO2 (branch fix/776-quit-double): a press of the quit button within 400 ms of a quit step does nothing (QUIT_GUARD_MS),
  so a double click no longer goes through both confirmations; each step gives the keyboard to Cancel. The words
  already say where things go ("drops all your equipment where you stand"). Tests: log_off_smoke.
P5 (branch fix/776-editor-discard): the profile editor's Back/Cancel and Escape ask once where the form changed since
  it opened (remember_form(), form_changed()): the line says "Unsaved changes. Press Discard changes to drop them, or go
  on editing." and the button reads Discard changes; the second press drops them; an unchanged form goes at once. Not
  done: "MUME says Orc: [Use MUME's]" for a race or sex that differs from MUME's (new behaviour: after stabilization).
  Tests: profiles_smoke (discard_checks), avatar_profiles_smoke, account_profiles_smoke, offline_start_smoke.
L2 (branch fix/776-login-back): "Waiting for MUME…" gives up after 10 s with no answer: the button comes back and the
  line says "No answer from MUME yet. Press again, or use the terminal." (check_wait()); the pass phrase step's label
  names the name it is for ("Account pass phrase for <name>"). Not done: a "Different name" way back from the pass
  phrase step -- what MUME takes at its password prompt to go back to the name is not known here (a live read of
  MUME's login, or MMapper's login handling, first). Tests: login_dialog_smoke, remember_login_smoke.
A2 (branch fix/776-rent-wait): a rent wait is kept as when it ends (waits: character -> deadline), not as MUME's words;
  the availability ("wait 5 min") and the selection's line show the time left and count down (tick_waits(), rows built
  again only when a word changes), and the wait goes once it has passed; a new session clears them as before. Tests:
  account_screen_smoke (five minutes on, one left; then gone), account_select_smoke.
A3 (branch fix/776-create-step): the character select shows one page at a time -- the list's page (everything from the
  account line to the info panel, in one box: list_page) or Create's -- so no list part is left over while Create
  shows; MUME's notice stays on both pages; Create's problem stands right under its field and its Cancel and Create
  in a foot of their own (create_foot, through window_foot). Tests: account_screen_smoke, the other account smokes,
  window_frame_smoke.
SH1 (branch fix/776-shop-sell): a carried row shows one of the two: Offer until the keeper's price is known, then Sell
  beside the offered money, so a sale is made knowing its price; the buy total is in warning past the purse. Not
  changed: the purse's age stays the mark it has (" ·" aging, "(stale)"). Tests: shop_window_smoke, inventory_actions_smoke,
  trade_windows_smoke, architecture_smoke.
R1 (branch fix/776-room-copy): with the Developer menu off Copy is a plain button (as text) that says "Copied"; the
  menu of formats, JSON in it, shows only with the Developer menu on (no menu of one live item and a greyed one); the
  pinned button reads Unpin (the title says "(pinned)"). Not done: the dim "Pinned: not the room you are in. [Show
  current room]" line -- the window does not know the room the player stands in; left for the medium list. Tests:
  developer_words_smoke, room_card_smoke, room_window_interaction_smoke, window_frame_smoke.
T1 (branch fix/776-card-primary): the card's lead verb is lit (primary, on a row of its own) only when it is a keeper's
  role's or a container's verb (Look in, Open, Get from…); where the first verb is plain Examine it leads unlit, in a
  row with the other verbs, no break forced. Tests: thing_card_smoke, keeper_card_smoke, hover_card_smoke, examine_popup_smoke.
E1 (branch fix/776-examine-stack): stacked (narrow), the examine card's actions stand right under the condition lines
  (the condition, its bar, the Consider verdict), before the facts and prose, not last; every action's hint, the special
  Consider and Give too, goes through KeyHints (Alt), no tooltip. Kept as a column, not a flow. Tests:
  examine_popup_smoke, examine_marks_smoke, lockpick_examine_smoke, thing_card_smoke.
P4 (branch fix/776-body-pose): the body row reads "Body 2 of 5" (the model's file only in its tooltip); the pose
  buttons are toggles in one group, the pose shown pressed, by a click and by the slow cycle alike (show_pose()). Not
  done: the narrow "Pose: Stand < >" stepper (layout, held with the wording items). Tests: profile_creation_smoke,
  profiles_smoke, avatar_profiles_smoke, window_frame_smoke.
O1, behaviour part (branch fix/776-offline-empty): the offline list's column header is hidden while there is no
  profile (the empty line alone). Held with the wording items: the Role column's words and Discovery as words.
  Tests: offline_start_smoke, window_frame_smoke, window_fit_smoke, start_screen_smoke.
FIX.776 left after this: wording and layout only (S1-S3, L3, P2, P6, P7, I1, A4, A5, SK1, R2, C1, C2, the rest of O1,
  P4's narrow stepper, R1's pinned-elsewhere line, P5's "Use MUME's"): held until after the review (stabilization).

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Quit: a double click no longer goes through both confirmations.
- Profile editor: Back with unsaved changes asks once (Discard changes); unchanged, it goes at once.
- Login: "Waiting for MUME…" gives up after 10 s and lets you press again; the pass phrase step names the account.
- Character select: a rent wait counts down and goes when it has passed.
- Character select: Create shows as its own page, its Cancel and Create in its own foot.
- Shop: a carried item shows Offer until the keeper's price is known, then Sell beside the price; a buy total past your purse warns.
- Room window: Copy is one button that says Copied (formats only with the Developer menu); a pinned room's button reads Unpin.
- Item cards: the first action is lit only for a keeper's or a container's verb (Look in, Open), not plain Examine.
- Examine card, narrow: its actions stand right under the condition lines.
- Profile creation: the body row reads "Body 2 of 5"; the pose buttons show the pose pressed.
- Offline start with no profile: just the empty line, no column header.

Still open: the wording and layout items held until after stabilization (S1-S3, L3, P2, P6, P7, I1, A4, A5, SK1, R2, C1, C2, the rest of O1, P4's narrow stepper, R1's pinned-elsewhere line, P5's "Use MUME's").

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: landed bc015aba6 2026-12-02; record lists still-open wording items
