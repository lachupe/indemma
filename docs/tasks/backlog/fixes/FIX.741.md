---
id: "FIX.741"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "301d1ceb2fe5 2026-12-04"
stage: "shots"
branch: "fix/lane1-small"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.741 on a main checkout with a Godot slot"
prove_by: "log_off_smoke"
---

# FIX.741 — log_off_smoke red on main: the innkeeper ask waits for FIX.714 gate the test never opens
## Goal and scope

Found by the UI fixes session (2026-11-30) and filed at the Laptop Coordinator's request: tests/log_off_smoke.gd fails on
main and runs to its 600 s timeout. Its checks "at an inn the innkeeper is asked first", "MMapper is asked for
inn.offer" and "Rent is offered" fail, the dialog saying "The innkeeper could not be asked: Not now: the room is not
quiet (not known yet)."

Cause: FIX.714 (99de4ca04, "one gate for every automatic command: no fight, a known room, five quiet seconds") made
TradeState.request() refuse an automatic request while SessionGate.auto_wait() is shut. The log off asks the innkeeper
as one (LogOffController.open(): `inn.offer` with AutoCommands.SOURCE_LOG_OFF). The smoke puts a character in the game
but never makes the room known (Room.Chars, the vitals) nor lets five quiet seconds pass, so the gate stays shut. The
behaviour is FIX.714's rule as decided (the user, 2026-11-29: no automatic command in or right after a fight); the
smoke is what is out of date. First main commit with it: 5174597b3 (11-30 05:32, the first-parent main commit that
contains 99de4ca04).

Owned: tests/log_off_smoke.gd.

## Acceptance

- log_off_smoke passes on main: the room and its people known, the vitals come, the gate clock moved past the quiet
  seconds before each Log off opens.

## Validation

log_off_smoke; quick_gate.

## Decisions and evidence

The game is unchanged: asking the innkeeper stays an automatic command behind the gate (FIX.714). In a fight or within
five seconds of the last command the dialog says the innkeeper could not be asked, and Drop the link and Quit stay.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/lane1-small (record only)
Implemented: already on main. The smoke is what was out of date (the ticket's own words: FIX.714's gate is the rule
as decided), and main's tests/log_off_smoke.gd already opens the gate: in_game() feeds Protocol.CHAR_VITALS,
Protocol.ROOM_INFO and Protocol.ROOM_CHARS_SET, gives the gate a clock and moves it past the quiet seconds (quiet())
before each Log off opens. The branch fix/log-off-smoke-gate came in with the fresh history of 2026-12-01 (aed458f61).
The triage note "no Char.Vitals in the smoke" read the literal package name; the smoke names it by its constant.
Validation: log_off_smoke alone on origin/main 2026-12-03 (fix/lane1-small, same file): ok, 22 checks, exit 0.
Next action: land (record only; nothing in the game changes)
Blockers / unverified: no red-before run on this branch: the fix was already on main.
