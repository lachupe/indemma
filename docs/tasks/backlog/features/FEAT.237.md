---
id: "FEAT.237"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.237 — The first minute: start, login, account screens
## Goal and scope

The first minute: the login card stands over a fully drawn world and a full HUD (room panel, minimap, twelve cells, mood pills) before any character is in the game, although MapGate should draw the map only in game (FEAT.219) - check whether the capture lifted the gate or the gate is not holding (`00-before-login.png`). Start has two unmarked default buttons and no line on what the client is or that MMapper is needed; login buttons are left-aligned and equal; after a disconnect the inn stays drawn, the old tell floats and no start window returns (`03-after-rent.png`).
Overlap with FEAT.195 (disconnected and void states): one notice style for both.
Needs the follow-up captures 2 (start screen three states, account screen with 1, 5, 12 rows) and 3 (login without a character) first.
Files: start_screen.gd, login_dialog.gd, account_screen.gd, map_gate.gd, app/start_controller.gd.

## Acceptance

- Before a character is in the game no room panel, cells or mood pills show.
- The start card says in one line what it is and that MMapper is needed; Log in and Play are the marked primaries at the right.
- The pass-phrase reassurance sits under its field at 11 px.
- After a disconnect the start window returns and nothing stale floats.

## Validation

The two follow-up captures first; a rule test that the HUD is hidden before a session; a live check per docs/manual/live-play.md (branch docs/live-play-manual): start, log in, rent out.

Source: Fable UI/UX review 2026-11-12, T13. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions

Decided by Fable, 2026-11-12, user asleep:
- The gate (FEAT.219) holds in every online run: a real run with no start window (--no-profile, --profile= with a link,
  the live driver) counts as logged in once MMapper's session state arrives, so world and HUD stay hidden until the
  character is in, and a MUME or link drop brings the start window. Tests and captures (runs that keep no settings)
  stay ungated.
- Start card: the title stays "MUME" (HERO 20); the line under it "A 3D view of the game. It plays through MMapper."
  at 11 px dim; the MMapper status line below unchanged.
- Login: the reassurance in the grid right under the pass phrase field, 11 px dim, words unchanged; the keychain note
  "Logins are not remembered on this machine: no keychain." at 11 px where the Remember choice would stand.
- One notice style with FEAT.195 (see there).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-6 worker)
Commit: mume3d feat/ui-package-6
Implemented: the follow-up captures (tools/first_minute_capture.gd: start probing/ready/absent/connecting, login,
account 1/5/12 rows, void, after disconnect; before/ and after/ in storage-notes/ui-package-6-2026-11-12/). Finding:
the gate held in the normal start flow; the review's busy login shot came from the live driver's --no-profile run
(the idle phase never gated). Now gated in every real online run. Start line, login reassurance and keychain note as
decided; floating tells cleared on leaving the game. Button order and primaries were already done by FEAT.239.
Account rows read fine at 1, 5 and 12 rows (no change).
Validation: tests/startup_in_game_smoke.gd (the online --no-profile path gated, drop -> start window, tells cleared),
disconnect_start, start_screen, session_gate, account_screen smokes green on arch; pictures as above.
Next action: live check per docs/manual/live-play.md with the user's say: start, log in, rent out (the start window
returns, nothing floats).
Blockers / unverified: no live run.
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 1e79769ce and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
