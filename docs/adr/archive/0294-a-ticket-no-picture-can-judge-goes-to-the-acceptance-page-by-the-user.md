# 0294 — A landed ticket goes to the acceptance page without pictures only by the user's word, through `stage ID ask-user`
Status: superseded by 0511
Date: 2026-12-08   Decided by: the user
Tags: acceptance, verify, tickets, process   Tickets: FEAT.557, FIX.791

## The user's words
> perf and sound - land and ask-user

> ok, skip screenshots for all this tickets, we think we are done with into the category "user acceptance". I will take a look later.

(The first answered how to finish the sound and performance tickets no picture or test can judge; the second was said of the
twenty landed tickets waiting at stage `shots` listed under Consequences.)

## Context
FIX.791's guard lets a ticket reach stage `user` (the acceptance page) only from `tools/verify_tickets.py apply` (a verifier's pass
with its pictures), `prove` (its named tests on main, never a map edit, ADR 0222) or the one-time `verified_before` of 2026-12-02.
Sound, performance on the user's own machine and feel cannot be judged by an off-screen picture, so such tickets stopped at `shots`
with their question in a stage note; the user then chose to judge a further set himself rather than wait for pictures.

## Decision
1. A landed ticket waiting for pictures (stage `shots` or `live`, its `landed:` intact) moves to stage `user` without pictures only
   through `python3 tools/task_index.py stage ID [ID...] ask-user --why="..." [--question="..."]`. The why quotes the user's decision:
   it names the user and the day he decided; the verb refuses a missing one.
2. The verb writes `asked_user: "<day> <landed sha> <seal> <why>"`; no other tool and no hand writes it. `task_index.py check`
   rejects a field whose seal does not match its ticket, day, landing and why (a hand-written or hand-edited one). It stands for the
   pictures only for the landing it names: a new landing needs a new ask.
3. The question goes to the stage note (`--question`); a `## Question for the user` section stays as it is and the page asks it too.
4. `tools/accept.py` shows such a row with its question and why, the line "no picture, decided by the user's word DAY", and no picture;
   Done and Broken work as for any ticket.
5. The user's word of 2026-12-08 covers every kind, map edits included, for the tickets it named; any further use needs the user's
   word again, quoted in its why. Everything else of FIX.791's guard is unchanged.

## Why
The user judges sound, play and feel himself; a picture cannot, and waiting for one keeps finished work off his page.

## Consequences
- Moved to stage `user` on 2026-12-08: FEAT.441, FEAT.529, FEAT.530, FEAT.531, PERF.41, PERF.52, PERF.53, FIX.831, MAPEDIT.1356,
  FIX.205, FIX.582, FIX.366, FIX.879, FIX.905, FIX.926, FIX.724, FIX.878, FIX.890, FEAT.501, FIX.857.
- Refines ADR 0063 (a verifier judges a ticket's pictures before the user sees it), FIX.791's guard and ADR 0222: a third way into stage `user`, by the user's word, beside pictures and test proof.

## Sources
FEAT.557; FIX.791; tools/task_index.py (`ask_user`); tools/accept.py; tests/test_ask_user.py.
