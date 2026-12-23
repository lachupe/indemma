---
id: "FIX.1438"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: []
landed: "304ce086c4ad 2026-12-22"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_request_cameras.py", "test_closing_rule.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "304ce086c4ad 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1438 --session=NAME)"
implementers: ["session of commit c658181ccf, name not recorded"]
---

# FIX.1438 — The closing rule sees a request camera that stands outside the ticket's record
## Goal and scope

Request: Orga, 2026-12-22, from the closing sweep: 19 of 52 tickets closed that night had a request camera outside their record, and the tool did not see it. The user's rule (ADR 0521): a ticket whose original request stored a camera needs a passed picture.
Outcome: request_cameras() reads every place a camera can stand, and every way to close a ticket asks it.
Excluded: reopening tickets and writing the links of the existing ones.
Constraints: ADR 0521, ADR 0400.

Fact and owner: no registry fact (process tool); the owner is tools/request_cameras.py.

## Acceptance

- A camera in the record, in the kept find of a linked request, in the linked ticket or in that ticket's own request holds the ticket until its picture passed.
- Two cameras need two pictures, and the capture draws each.
- A request only named in the text is reported as unclear, never decided.
- A find that cannot be read is unknown and holds the ticket.

## Validation

test_request_cameras.py, test_closing_rule.py, test_verify_tickets.py

## Decisions and evidence

- Of 211 tickets closed since 2026-12-18 the rule would hold back FIX.1173 (its picture passed 2026-12-19, only the link is missing) and FIX.1218 (quotes a request of FIX.794). 43 more were closed by the user's own word. List: <storage>/orga-audit-1221/do-closing.md.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch fix/closing-cameras-1222, on prep/nobake4-1222
Next action: an independent review, then the landing. Then link the 19 reopened tickets with set ID --request=ID.
Blockers / unverified: none known

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_request_cameras.py, test_closing_rule.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
