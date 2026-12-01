---
id: "FIX.741"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-30 CET
Commit: branch fix/log-off-smoke-gate
Implemented: the smoke opens the gate (Char.Vitals, Room.Info, Room.Chars.Set fed; the gate clock moved by quiet())
Validation: log_off_smoke; quick_gate
Next action: land
Blockers / unverified: none
