# 0222 — A ticket that changes only tests or tools closes on its evidence, not on the acceptance page
Status: accepted, revised in part by 0371, 0521
Date: 2026-12-02   Decided by: the user (via the coordinator)
Tags: verify, tickets   Tickets: FIX.554, FIX.560, FIX.609, FIX.610, FIX.633, FIX.675, FIX.750, FIX.751, FIX.756, FIX.757, FIX.758, FIX.759

## The user's words
> I'd say close on evidence. We got to get this pile off

(The answer to: "should tickets that change only tests or tools close on their test evidence instead of coming to your acceptance
page? I recommend yes; picture and play tickets would still always come to you." The user had skipped 24 of 26 tickets on the page:
"I could only accept two at the moment, the rest requires online play".)

## Context
The acceptance page of 2026-12-02 held 26 tickets. Twelve of them changed only a test, a tool or a data note: a red smoke that passes on
main, a slot count, a stale fixture. There is nothing in the game for the user to look at, so the page could only ask the user to trust
the note.

## Decision
1. A ticket whose change is only tests, tools or records, with nothing the player sees, closes (status done) when its evidence holds:
   its named tests pass on main (`tools/verify_tickets.py prove`) or its stage note records that check. It never goes to the acceptance
   page.
2. A ticket with something to look at (a room, a picture, the HUD) or to play still reaches the user only through a verifier's pass
   and closes only by the user's Done (AGENTS.md "Integrate", FIX.791).
3. In doubt, the ticket goes to the user.

## Why
The user's time goes to what only the user can judge: looks and play.

## Consequences
- The 12 test-only tickets on the 2026-12-02 page are closed on their notes (listed above).
- Picture and play tickets are unchanged: a verifier pass, then the page.

## Sources
The coordinator's notes, 2026-12-02; storage/acceptance/2026-12-02-2237.json.
