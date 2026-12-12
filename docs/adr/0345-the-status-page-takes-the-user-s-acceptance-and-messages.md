# 0345 — The status page takes the user's acceptance and messages: clicks are events, records change only by accept apply
Status: accepted
Date: 2026-12-12   Decided by: the user (the design points by the session building it)
Tags: process, tickets, acceptance, sessions   Tickets: FEAT.583

## The user's words
> "add acceptance tool to the status tool! expand the waits-on-you section, if possible with screenshots you took, so that I could enlarge, take a look at the screenshots and decide. Ask questions over there as well, with input field and buttons "you decide", "submit" and "do not understand, lets talk". How can I open the tool on the laptop without big hassle?"
>
> "integration of acceptance tool and communication board visible on the tool. So i could read and may ne send messages as well"
>
> "tickets and machine are default; landings, communication, topics are different tabs. And that the layout is currently quite a bit off"

## Context
The status page showed what waits on the user as text, and the user answered on a second tool (tools/accept.py, served on
the test machine). A click on the status page must reach the session that waits for it, and a ticket record lives in the
repository, which only a landing on main changes.

## Decision
1. The page is in tabs: Tickets and machines (the default: what waits on the user, the ticket counts, the machines),
   Acceptance, Communication, Landings (recent landings and the queue), Tracks and topics (with the sessions). The
   Acceptance tab of `tools/status.py page` shows, per ticket at stage `user`, its title, the pictures kept with
   it (click to enlarge, arrow keys between them), its last hand-over note and the buttons Accept and Not yet (a note is
   needed for Not yet); per question or decision its text, the recommended option, an input and the buttons You decide,
   Submit and Do not understand, let's talk.
2. Every click is an event of the state store, written by the page's tool (ADR 0306): `answered`, `delegated`, `talk`,
   `verdict`, addressed to the ticket's owner (the coordinator when it has none). `talk` also sends a board message to the
   owner and to the coordinator; `delegated` also tells the coordinator. `tools/status.py answers` lists the unread ones
   and they show in the inbox and at each prompt.
3. Accept and Not yet write a results file in the format `tools/accept.py apply` reads (Done, Broken with the note). A
   record changes only through that command, on a branch the coordinator lands (skill indemma-acceptance); the page never
   edits a record and a click never sets a stage by itself.
4. The Communication tab lists every message, note and response of the board, newest first, the user's unread marked,
   and sends as the user: a message to a session, a role, a machine or `all`, an answer to a question addressed to the
   user, a reply in a thread, and "mark read". Each is written by `tools/status_messages.py` (post, respond, ack), the
   same functions `tools/status.py say`, `answer`, `reply` and `ack` use, with the user as author (`actor: user`, no
   session) even when the page's server was started from a session. Nothing in a message is run.
5. The page listens on 127.0.0.1 alone by default; a post is accepted only with the page's own token, a Host of this
   server, an Origin (when sent) of this server, no cross-site fetch mark and a JSON body; pictures are served by ticket and number from the names
   the records hold, never by a path from the request.

## Why
One place for the user's looks and answers, with no second server to start. A record change stays one path (accept.py
apply) so the landing rules of the pipeline hold (ADR 0222, 0294).

## Consequences
The user's Accept is visible at once (a verdict event) but closes the ticket only when the coordinator applies the file.
accept.py stays for the test machine's own page.

## Sources
FEAT.583; docs/manual/status-board.md; tools/status_accept.py.
