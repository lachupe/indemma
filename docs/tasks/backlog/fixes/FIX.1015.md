---
id: "FIX.1015"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "91dc85a6e71e 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1015 — A MUME login always plays the character's profile, made from MUME's data where none exists
## Goal and scope

A login that did not pass the client's character select (MMapper's remembered login, a session already in the game)
played no profile where the character had none: the HUD had no portrait, body or settings of its own. The user,
2026-12-09: "When i log in mume, i somehow skip profile dialog. So there is no profile and this is not correct." The
rule is ADR 0309. Paths: `src/runtime/app/profiles_controller.gd`, `src/runtime/app/session_controller.gd`.

Fact and owner: none (which profile is played is decided in `ProfilesController.check_observed`, the one place now)

## Acceptance

- Once MUME names the character in the game, the profile of that name is played; none stored, one is made from MUME's
  race, side and subrace and played, and one line says so.
- A profile whose race, side or class differs from MUME's takes MUME's; its body follows the race.
- A name remembered from the character before (after rent, quit, the account menu or a closed link) switches nothing.
- The character select's creation form still opens for a character without a profile.

## Validation

`tests/profiles_smoke.gd`, `tests/account_screen_smoke.gd`; quick gate. A live look with the user's character is the
user's (a login through MMapper's remembered account).

## Decisions and evidence

The cause: `play_named_character` only looked for a stored profile, and `check_observed` wrote a "Not acted on yet"
line where the names differed. Both are replaced by `profile_of_character`, and `on_account_play` is deleted
(`before_account_play` and `check_observed` cover it). Fable's calls, the user away: no form interrupts a live game;
the sex was the profile's until MUME's GMCP began to send it (2026-12-09): now it is taken like race and class. Told to the Builtin Client session: character-level settings key on the profile's name.

## Handoff / resume

Updated: 2026-12-09
Commit: branch fix/start-screens
Implemented: the rule above
Validation: the named tests and the quick gate on the branch
Next action: none
Blockers / unverified: not tried against live MUME

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (91dc85a6e7 2026-12-09 A MUME login always plays the character's profile); not re-verified by picture.
