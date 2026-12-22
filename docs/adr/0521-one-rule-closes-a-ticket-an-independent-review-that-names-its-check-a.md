# 0521 — One rule closes a ticket: an independent review that names its check, a PERF number, or the user's own dated words
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: tickets, verify, acceptance, process, tooling   Tickets: FIX.1412

## Evidence
The user, 2026-12-20 (status board event of 20:32:47Z, about FIX.1000):

> Please, skip picture checks for tickets, which do not have proper cam setting stored from the original ticket. If you
> cannot reproduce the same shot - skip it, just land then!

The user, 2026-12-21, of MAPEDIT.1484, 1485, 1487, 1489 and 1513:

> The 5 don't need a review, this was the review, close them

(In the House Kit chat, 2026-12-21, 16:21 local time.)

The user, 2026-12-22, to the Documentation session:

> Well, closing today - close as much, if you are sure. Or have a screenshot etc. But todays closing is an alerted
> situation. WE have to do that, due to time

The user, 2026-12-22, "1-2 yes" to Orga's first question: "Closing rule: use it, and change the tool so your own word also
closes a ticket?" The rule below stood in that question, with its drawback: some visible fixes close without anyone
looking at them.

## Context
Commit 9533d08f8d closed a landed ticket without a stored camera and asked for no review and no check. Tickets with a
`verification` plan could not close at all without a second review after the landing, because a review recorded before it was deleted
at hand-over and again at landing. The user's own word did not count anywhere outside the acceptance page.

## Decision
1. Before landing there is one independent review. It names the check that proves the fix.
2. A ticket closes at landing when its record holds that review and that check. Otherwise it stays open and says what is missing.
   - The review names the reviewer (who did not implement the ticket), the day, the commit judged, the verdict and its source.
     It holds for one landing. New work on the ticket and another landing each need a new one.
     The commit judged holds the work the landing names; only merges and text (`.md`) may follow it up to the
     tip of the branch that lands.
     The record names the builder, so the review can be seen to be independent, and who entered the review.
   - A HOLD stands through pickup, hand-over and landing. Only the reviewer who gave it, or a recorded answer to it, lifts it.
   - The check is a `test_*.py` or `*_smoke` that is on main.
   - Decided by the coordinator (Orga), 2026-12-22, not by the user: for work done only in the shared C++ libraries the check may be a
     Qt suite of theirs (`indemma-libs:TestName`) and the landing a commit of theirs that holds the newest one naming the ticket,
     both on indemma-libs' main. A ticket with work in this repository too lands and is reviewed here; the library suite then
     only stands beside a check from here.
3. Pictures are taken only when the original request stored a camera. There the passed picture check stands for the named check.
   The camera counts wherever the request is kept (the record, the ticket it comes from, the kept find), and where the link is only
   guessed from the text or the find cannot be read, the ticket stays open and says so.
4. A PERF ticket closes on its measured number in place of a named test.
5. An open question to the user, a failed check or an answer of the user newer than the review, a hold, and work that goes
   on, has not landed or landed only in part keep a ticket open. A ticket the user was asked to judge waits for his verdict.
6. The user's own dated word about a ticket closes it, whatever else is missing. The record keeps the exact quote, the day and the
   source. It counts at the moment of closing only: a ticket reopened later needs a new word. A session's opinion is never the
   user's word. His general word for 2026-12-22 (above) does not close a ticket by itself: it means that day is spent
   confirming evidence, and every ticket that has it, or a passed screenshot, is closed.
7. The rule holds for tickets that landed earlier too, with or without a `verification` plan.

One function answers the question, `missing()` in tools/verification_routes.py. The landing, `task_index.py set ID done`,
`ticket_review.py`, `verify_tickets.py` and `accept.py` ask it; no other place decides.

## Why
The user wants finished work off the list without picture runs that prove little, and accepts the drawback. The review and
the named check keep a second pair of eyes and something that turns red when the defect returns.

## Consequences
- Revises ADR 0222: test proof alone no longer closes an older test-only ticket, it needs the review too. A proof still names the check.
- Revises ADR 0370: a ticket without a stored camera needs no picture, whatever its plan says. Older tickets follow the same
  rule instead of the former workflow, and "confident closure" without a review ends.
- Revises ADR 0371: the review comes before the landing and is the only one. `prepare` and `apply` stay for a landed
  ticket that has none. Planned scenarios, measurements and live checks are recorded but do not hold a closing by themselves.
- Revises ADR 0417 step 3: a visible fix without a stored camera closes on its review and named check. One with a camera closes on
  the verifier's pictures and its review.
- Revises ADR 0511, which carries 0370 and 0371, in the same points; its note on 2026-12-22 is read as in point 6. A passed picture
  check no longer sends older tickets to the acceptance page: it closes a reviewed ticket, else the ticket waits for the review.
- Known limits: a side branch merged into the branch after the review looks like a merge of main and is not noticed. Code after the
  `Fixes:` commit is noticed only while the record names the branch and its tip is known.
- ADR 0294 stays: a ticket goes to the acceptance page without pictures only by the user's word.
- A ticket whose work never lands on this repository's main (a decision, another repository, bought models) closes by the
  user's word or as superseded.

## Sources
FIX.1412; the status board, 2026-12-20 and 2026-12-22; tests/test_closing_rule.py.
