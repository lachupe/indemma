---
id: "FIX.1412"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Orga closing rule"
verification: {"test": "Every way to close and every refusal of ADR 0521 holds"}
topic_plan: "self"
fast_check: "tests/test_closing_rule.py"
deep_check: "the ticket, landing, feed, verifier, acceptance and records tests, and a read-only dry run over the 250 landed tickets"
implementers: ["Orga closing rule", "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17", "orga-closing-1222"]
stage: "in-progress"
branch: "feat/closing-rule-1222"
worktree: "mume3d-closing"
stage_note: "Closing rule in one function"
assignment: {"session": "orga-closing-1222", "name": "Orga closing rule", "machine": "archalpha", "worktree": "mume3d-closing", "branch": "feat/closing-rule-1222", "started": "2026-12-22T00:30:07Z"}
---

# FIX.1412 — One rule closes a ticket: a review that names its check, a PERF number, or the user's own words
## Goal and scope

Request: the user, 2026-12-22, "1-2 yes" to Orga's question "Closing rule: use it, and change the tool so your own word also closes a ticket?" (the rule and his earlier words: ADR 0521).
Outcome: one function decides whether a ticket may close and says what is missing. The landing, set done, ticket_review, verify_tickets and accept ask it. A command closes on the user's quoted word. A read-only list shows every landed ticket that closes or what it lacks.
Excluded: closing any ticket. That follows once this has landed.
Constraints: ADR 0521 (revises 0222, 0370, 0371, 0417 and 0511 in part), ADR 0400 (records on ledger), ADR 0294 (ask-user).

Fact and owner: no registry fact (process tool); the owner is missing() in tools/verification_routes.py.

## Acceptance

- A review recorded before the hand-over closes its ticket at landing when its named check is on main.
- A landed ticket without that review or check stays open, and its stage note says what is missing.
- A ticket whose request stores a camera waits for its pictures; a PERF ticket waits for its number.
- An open question, a newer failed check, a hold or unfinished work keeps a ticket open.
- The user's word closes a ticket only with a quote, a day and a source, and the record keeps them.
- Tickets with and without the verification field follow the same rule.

## Validation

test_closing_rule.py, test_verification_routes.py, test_tied_feed.py, test_stage_evidence.py, test_records.py

## Decisions and evidence

- Found: set_status refused only tickets with a verification plan; older ones closed with no question. A review recorded before the landing was deleted at hand-over (set_stage) and at landing (stage_one).
- Dry run against the audit's table of 250 tickets: <storage>/orga-audit-1221/do-closing.md.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch feat/closing-rule-1222 (it contains docs/skills-refresh-1222)
Next action: an independent review, then the landing. After it: record the old reviews (ticket_review.py record) and close by the list (ticket_review.py closing).
Blockers / unverified: none known
