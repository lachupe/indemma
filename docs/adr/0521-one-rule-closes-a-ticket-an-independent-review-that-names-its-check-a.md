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
   - The check is a `test_*.py` or `*_smoke` that is on main.
3. Pictures are taken only when the original request stored a camera. There the passed picture check stands for the named check.
4. A PERF ticket closes on its measured number in place of a named test.
5. An open question to the user, a failed check or an answer of the user newer than the review, a hold, and work that goes
   on or landed only in part keep a ticket open.
6. The user's own dated word about a ticket closes it, whatever else is missing. The record keeps the exact quote, the day and the
   source. A session's opinion, or its reading of a general permission, is never the user's word on a ticket.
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
- Revises ADR 0511, which carries 0370 and 0371, in the same points. Its exception for 2026-12-22 is a general permission
  and closes nothing by itself.
- ADR 0294 stays: a ticket goes to the acceptance page without pictures only by the user's word.
- A ticket whose work never lands on this repository's main (a decision, another repository, bought models) closes by the
  user's word or as superseded.

## Sources
FIX.1412; the status board, 2026-12-20 and 2026-12-22; tests/test_closing_rule.py.
