---
id: "FIX.183"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.183"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.183 — Idwar's profile portrait not drawn when connected
## Goal and scope

The user (2026-10-14): "Profile image for Idwar is not rendering, at least when I am connected." The player's frame
(top-left UnitFrame, `src/runtime/hud/avatar_portrait.gd` through `UnitFrame.set_profile()`) draws the played profile's
chosen portrait. When Log in reaches a character that is already in the game (MMapper still playing it, or a
character entered without the client's character select), no profile was played at all, so the frame showed the
empty silhouette, the body stayed the default, and nothing was kept for the character.

Owned paths: `src/runtime/app/profiles_controller.gd`, `tests/connected_profile_smoke.gd`.

## Acceptance

- With no profile played and MMapper attached to MUME, MUME naming a character (Char.Name / Char.StatusVars) plays
  the stored profile for that character (`ProfileStore.find_character()`), and the frame draws its chosen portrait.
- `--no-profile` still plays none; a character with no stored profile leaves the run as it is.
- A profile already played is not replaced by another name the game says (the existing doubt line stays).

## Validation

`tests/connected_profile_smoke.gd` (new, mapless, simulates MMapper's Session.State + Char.Name + Char.StatusVars):
red on the unfixed controller (3 checks failed), green with the fix.
`tools/quick_gate.sh --map=/home/db/mume/adra.xml profiles_smoke account_profiles_smoke`: PASSED (6 of 6).
Not seen: the drawn portrait in the user's live session.

## Decisions and evidence

- Root cause: `ProfilesController.check_observed()` (src/runtime/app/profiles_controller.gd, the first line of the function
  on main 64dd9ba9b: `if explorer.profile.is_empty() or explorer.profiles == null: return`) returned as soon as no
  profile was played, and the only other route that plays a profile for a MUME character is the client's character
  select (`before_account_play()` / `on_account_play()`). `StartController.on_session_state()` closes the start window
  when MUME is already "playing", so that route is never reached.
- Evidence from the user's data (`user://profiles`): the session of 2026-10-14 23:06 connected (play.log
  "collector: free to ask" 23:08:26), and idwar/profile.json was rewritten at 23:09:56 while the index kept
  `"last": "ennor"` and Idwar's `last_used` stayed 2026-10-11. `apply_profile()` always touches (sets both), so no
  profile was played in that session; the 23:09:56 write fits an edit in the profile screen, which
  `on_profile_edited()` ignores for a profile not being played. Idwar's profile and portrait
  (`man--cleric--male--02`, file present) are valid: offline, playing the profile draws it.
- Fix: `check_observed()` now calls `play_named_character()` when no profile is played; `--no-profile` sets
  `_no_profile` and keeps the old behaviour.
- Open question for the user (not acted on): while another profile is played and MUME names a different character
  with a stored profile, should the client switch to it? Today it only says so in the Info tab ("Not acted on yet").

## Handoff / resume

Updated: 2026-10-14 CEST
Commit: branch fix/idwar-portrait (see the branch head)
Implemented: play the stored profile for the character MUME names when no profile is played (connected straight into
the game); regression test tests/connected_profile_smoke.gd.
Validation: quick gate PASSED, 6 of 6, logs /tmp/mume3d-gate-175123; the new test was red before the fix.
Next action: the user logs in as Idwar with MMapper already in the game and checks the portrait in the top-left frame.
Blockers / unverified: the drawn result in a live session.
Proposed TODO / changelog text: Logging in to a character already in the game now plays its profile, so its portrait,
body and progress appear (FIX.183, Idwar's portrait missing when connected).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
