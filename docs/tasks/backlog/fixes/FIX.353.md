---
id: "FIX.353"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.353 — After renting the command line reads "Observing - another client owns the session" though no other client is attached
## Goal and scope

Live test 2026-11-02, right after renting at the Crown of Arnor Inn: the dialog said the character rented and MUME closed the
connection (correct), the Log said "Rented. The character has rented and left the game", but the command line's hint read
"Observing - another client owns the session" (picture storage/play-test/out/shots/46-after-rent.png, 49-offline-play.png)
although this client had been driving a moment before and no other client was attached. The top bar still said "MMapper
disconnected" with "Time unknown". The same line later showed "Driving - at the menu" after a new start.

## Acceptance

- After a rent or quit the command line says the truth ("Not in the game") and never claims another client owns the session
  unless MMapper said it does.
- FIX.34 is checked in this state: the map can still be travelled (Play offline), see that record.

## Validation

A rule test with the role package sequence of a rent (driving, then the link closing) and the text it produces; a live repeat.

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: Verified live 2026-11-02 (Idwar, fix/play-test-bugs-1102 at ea66d474c): after a second rent command the line reads 'Not connected to the mapper', not 'Observing'. Closed on the user's word. The fix is on that branch, landed by the integrator. (tools/live_play_driver.gd, the user's character Idwar, The Grocery #3924 and the Crown of Arnor Inn #3926)
Next action: a worker reproduces and decides the wording or behaviour
Blockers / unverified: whether MMapper reported an observing role after the disconnect (the client's text may be right about what it was told)
