# 0206 — The Fable adviser role of ADR 0160 stands; an older "no Fable" note is void
Status: accepted
Date: 2026-12-01   Decided by: the user (recorded by the coordinator's rules worker)
Tags: process, agents   Tickets: none

## The user's words
> Be careful, if very tricky, involve fable

(overnight 2026-11-30/12-01, to the coordinator, as the user left it in charge.) The same day the user had Fable write the
organization and skills reviews of 2026-12-01 and said of them: "Assign to corresponding sessions".

## Context
The organization review of 2026-12-01 (finding 8) found three statements on Fable: ADR 0160 (2026-11-28) sends a call
that would stop a ticket, a disputed room or a special-place prompt before money is spent to a Fable adviser; the
workspace instructions give Fable the user's design questions while the user is away; a private memory note of one
provider (2026-11-20: "Yeah, no Fable for us, bro.") told agents to use Opus wherever the repo says Fable. The review asked
the user once; the user's words above, after the note, answer it.

## Decision
ADR 0160's Fable adviser role stands as written in [agent workflow, "Fresh agents and models"](../agent-workflow.md#fresh-agents-and-models):
a fresh Fable adviser for a very tricky or ticket-stopping design call, a disputed room, a special-place prompt before
spend, and reviews the user orders. Opus stays the default adviser for everything else. An unavailable adviser never
blocks.

## Why
The user's later words involve Fable for the very tricky calls and the user commissioned Fable's reviews; the 11-20 note
is older than both and than ADR 0160.

## Consequences
- The 2026-11-20 "no Fable" memory note is superseded; a session that carries it drops it (skill mume3d-start-session
  step 7). Memory notes are outside the repo: each machine's owner session deletes it there.
- No text change to ADR 0160 or the skills that already name Fable; skill mume3d-overnight quotes the user's words.

## Sources
`<storage>/reviews/2026-12-01/orga.md` finding 8; ADR 0160; the coordinator's brief to the rules worker, 2026-12-01.
