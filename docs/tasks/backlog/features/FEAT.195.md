---
id: "FEAT.195"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.195 — An idle character is pulled into the void: show a detached state, and expect to be moved on return
## Goal and scope

The user, 2026-11-03, in the live play test: MUME prints "You have been idle, and are pulled into a void." The character is then not in the room any more; any command brings it back. "However in some cases you return and get transferred out of some areas, like chest loot zones." After a longer time MUME closes the connection and the next line is its login prompt (seen at 17:37: the driver's `look` got "No character or account by that name").

Design:
- Read the void line (MMapper reads it, per the standing rule that parsing lives there) and the later disconnect, and send a state to the client: `void` (character out of the world, link alive) and `login` (connection dropped).
- The client shows it: the 3D figure and the room panel say "detached" (dim figure or a banner "In the void: any key brings you back"), so the room is not shown as if the character stood in it.
- On return the client re-reads the room (the character may have been moved out of an area such as a loot zone); no stale room, no stale targets.
- At the login prompt the client says "Disconnected" and offers to log in again (the account screen).

## Acceptance

- After the void line the client shows the detached state until the next command; after the return it shows the room MUME says the character is in.
- A dropped connection shows the login state, not an empty or stale world.

## Validation

A rule test on the line to state mapping; a live look (leave Idwar idle some 10 minutes, with the user's say).

## Decisions

Decided by Fable, 2026-11-12, user asleep:
- The void is in the game: the world and the HUD stay (no veil), vitals stay live; the figure, the people and the
  things are hidden and forgotten (re-read on return), targets with them. No dimmed figure (it would still say "you
  stand here"), no banner.
- Room panel: "In the void", line "Idle too long. Any command brings you back."; status pill "Connected · in the void".
- One notice style shared with FEAT.237: the room panel's away card (title and one line) for in-game away states
  (void, rented, quit, menu); the start window's notice for a link that is down. No toasts or banners. Floating tells
  are cleared on leaving the game, kept in the void.
- No `look` sent on return: the user's own command brings the character back; the client takes MMapper's last
  position until a Room.Info says otherwise.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-6 worker)
Commit: Indemma feat/ui-package-6; MMapper feat/void-state (cut from `mume3d`)
Implemented: MMapper reads "You have been idle, and are pulled into a void." into `game` "void" (GameStateLines, IN_VOID);
the next command sent to MUME makes it "playing"; a Room.Info in the void does not; nothing replayed or read is
forgotten; quiet reads and trade requests are refused "in the void". The client: SessionState.in_void/in_game, the away
state "void" (AwayWords), the gate keeps the world, no free travel in the void, MMapper's last position on return;
after an idle drop the start window says "Idle too long. MUME closed the connection."
Validation: MMapper TestFrontend.gameStateTest and TestCommandRunner (line to state, observer, refusals), ctest 38/38
on arch; tests/startup_in_game_smoke.gd (state mapping, void look, return, drop); off-screen pictures in
storage-notes/ui-package-6-2026-11-12/after/ (void.png, after-disconnect.png). No live test.
Fable's check of the result (pictures and diff): three must-fixes done: the vitals and the bottom bars stay in the
void (only the room's people, things and the pick are forgotten); a Room.Info in the void does not bring the client
back (only `game` "playing" does); the away card's one line shows under the title where the exits stood, whatever the
description toggle (every away state). Also: the void line alone or after a prompt only (no forged emote); no "In the
game." notice after the void. Left: the magnifier beside an away title; the unchecked Remember box is dark on dark.
Next action: morning live check, with the user's say: leave Idwar idle about 10 minutes (void line, then the drop),
type a command in the void (back, room re-read), note what MUME prints on return and whether a Room.Info and
Room.Chars come.
Blockers / unverified: whether MUME sends Room.Info/Room.Chars on the return; the idle time before the drop; whether
the drop closes the connection or shows the login prompt.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 482cab2b9 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: 482cab2b9 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-12: 482cab2b9 (old history, came over with the import aed458f614 of 2026-12-01). What is left is the live check: the character idle for about ten minutes. Open: an independent review and the named check (tests/startup_in_game_smoke.gd).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
