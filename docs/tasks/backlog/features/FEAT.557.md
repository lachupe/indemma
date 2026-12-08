---
id: "FEAT.557"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.557 — An ask-user route into stage user for tickets no picture or test can judge (sound, performance)
## Goal and scope

The user, 2026-12-08: "perf and sound - land and ask-user". Tickets that no picture and no test can judge (sound, performance, feel) now stop at stage `shots`, because `tools/task_index.py` refuses stage `user` except from `verify_tickets.py apply` (a pass verdict with its pictures) or, for a ticket that is no map edit, `prove` (the FIX.791 guard). The shots session wrote each ticket's question into its stage note and left it there: FEAT.441, FEAT.529, 530, 531, PERF.41, PERF.52, PERF.53.

Build an `ask-user` route into stage `user`: a ticket whose record carries a `## Question for the user` (or an `ask_user:` field) with a reason why no picture or test can judge it, put to the user's acceptance page as a question to answer by listening or feeling, not as a picture to look at. The route is a verb of `task_index.py stage ID ask-user --question=... --why=...` (guard kept for everything else: map edits and picture-judgeable tickets never use it) and `accept.py` shows such a ticket with its question and no pictures. The user's answer closes (Done) or reopens (Broken) as for any ticket.

Needs: an ADR (the guard's new route, in docs/adr, same landing), the verb and its refusal rules, the acceptance page's rendering, a rule test (a map edit or a ticket with a picture plan cannot use the route).

## Acceptance

- FEAT.441, FEAT.529, 530, 531, PERF.41, PERF.52, PERF.53 reach the acceptance page with their questions; each answered by the user.
- `task_index.py stage MAPEDIT.x ask-user` is refused; the FIX.791 guard otherwise unchanged.

## Validation

Rule tests on the guard and the page's data (no browser needed); one look at the page.

## Decisions and evidence

- Related: FIX.791 (the guard), ADR 0222 (prove_by), the stage notes of the seven tickets. The user's sound answers so far: distance curve logarithmic by distance (indoors, outdoors and miniatures make "distance" tricky), keep the -9 dB dulling at reach for now.
