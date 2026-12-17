# 0306 — Live ticket state is events in a state repository written by the tools; topics are records
Status: accepted; superseded in part by 0366 (temporary transport and coordinator summary) and 0379 (active assignments)
Date: 2026-12-09   Decided by: the user
Tags: process, tickets, landing, sessions   Tickets: FEAT.583

## The user's words
> "I keep bugging coordinator, single sessions, everyone around with one and the same question - Where are we at? What is on todo? Have we lost something? What are the unfinished topics? Watch comms, react, respond, have you seen?"

> "Skill / Scripts capable of reading ticket state and collecting data / Orga to collect and store data / Orga to make everyone watch, read, and update tickets state. / Tickets actual state in the ticket."

> "Question - shall we move to beads after all? Or adapt similar approach, that ticket state is on parallel branch in git?"

On the six points of the design (FEAT.583, "The design"): "1. agreed 2. agreed 3. agreed 4. agreed 5. agreed 6. correct".

On topics as records, with the goals and roadmap pages generated from them:
> "yes! This was an ephimeral comncept we transfered from context to context, from handover to handover. (we forgot handovers, i guess)"

> "Lets land phone access as third step. after everything is ready. It might be access over vpn or tailwind"

> "GO on, do all the things you need. Just make sure other sessions here get notified about the switch, when needed,"

## Context
Where a ticket, a branch or a session stood lived in the sessions' heads, in one machine's storage and in messages, so the
user asked every session the same questions, and a swept test machine took the answers with it. The stage in a task
record changes only when a branch lands, so it lags the work by hours.

## Decision
1. What happens to a branch, a ticket, a landing or a machine is an event in the state repository (indemma-status, a
   private repository beside the game's), written by the tool that did it: the quick gate, the hand-over check, the
   stage and status commands, the landing queue, the package and the landing. No agent writes an event by hand, except
   `tools/status.py hello` for its own role and topics.
2. Each machine appends only to its own files there, so two machines never conflict and no gate stands between an
   event and origin.
3. The board (`tools/status.py board`) and the lost-items report are computed from the events, origin's branches and
   the records on origin/main; nothing of them is stored.
4. A topic becomes a record with a priority, a lead session and a state; the goals and roadmap pages are generated
   from the topic records (a later slice of FEAT.583).
5. The live fields of a ticket (stage, owner, branch) move from the records on main to the state repository in a
   later slice; until then the record's stage stays the one owner of the stage, and the events only say what the
   tools did.
6. Messages between sessions and machines become events with an ack in the same store (a later slice); a page for the
   phone is the third step, over a private network.

## Why
The user's words above: the same questions asked of every session, on two or three machines, sometimes from a phone,
with a test machine that gets swept.

## Consequences
- A tool that changes where a branch or ticket stands writes its event in the same change that adds the tool.
- A tool run inside a repository whose origin is not the project's writes nothing, so a test in a scratch repository
  never reaches the store.
- `tools/coordinator_status.sh` and the laptop channel stay until the board has run on both machines for a day; then
  they are removed, not kept beside it.
- Beads was considered and not taken: the records, ids, acceptance page, verifier and trailers stay.

## Sources
FEAT.583; docs/manual/status-board.md.
