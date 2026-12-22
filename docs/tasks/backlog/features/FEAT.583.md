---
id: "FEAT.583"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.583 — Status board: live ticket state in a state repo, topics as records, tool-written events, lost-items report, comms
## Goal and scope

The user, 2026-12-09: "I keep bugging coordinator, single sessions, everyone around with one and the same question -
Where are we at? What is on todo? Have we lost something? What are the unfinished topics? Watch comms, react, respond,
have you seen? So, we have a split setup - 2-3 machines, 2-3-4 agents, sometimes changing machines. How can we build a
tool, which will be able to track all of the above mentioned, show me the results and allow me to coordinate with may
be a few mouse clicks? I imagine a sort of dashboard." Complications, the user's: "sometimes I am on a phone only" and
"sometimes arch goes so low on memory, that it gets sweeped."

The user's frame, 2026-12-09: "Skill / Scripts capable of reading ticket state and collecting data / Orga to collect
and store data / Orga to make everyone watch, read, and update tickets state. / Tickets actual state in the ticket."
and "As next step - actual site accessible. Comms channel shall also move to this platform."

### The design (the user agreed to each point, 2026-12-09)

Not beads: our records, ids, acceptance page, verifier and trailers stay; its idea of state beside the code is taken.

1. **A ticket is two parts, each fact with one owner.** The record (the user's words, rooms, what done looks like)
   stays on main and lands with the code. The live fields (stage, owner session, machine, branch and SHA, what it
   waits on, next action) move to the state store and are deleted from the records on main. `task_index.py show`
   joins the two.
2. **The state store is a small private repository**, not a branch of the game's. Every session appends events to its
   own file, so pushes never conflict and need no gate; it survives a sweep of the test machine; a phone can read it.
3. **The tools write the state, not the agents.** The quick gate, the hand-over check, the landing, the package and
   the stage command each write their event as a side effect. Session-start and turn-end hooks write a heartbeat and
   print the session's unread messages.
4. **"Have we lost something?" is a script**: pushed branches not landed and silent for some hours; tickets in work
   with no live session; hand-overs without an answer; the user's unanswered questions; worktrees with uncommitted
   files.
5. **Comms are events in the same store**: a message has a sender, a receiver and an ack. The channel between the
   machines and the messages between sessions on one machine both go there; an unacknowledged message shows.
6. **The site is the second step.** First a report script that prints the board in a terminal; then the same data as
   a page, with buttons (ack, take this, land this) that write events.
7. **Phone access is the third step**, after everything else is ready. The user, 2026-12-09: "Lets land phone access
   as third step. after everything is ready. It might be access over vpn or tailwind" (read as Tailscale: a private
   network, so the page needs no public login). The page's host must not be the test machine alone, which gets swept.

Build order (the user agreed): the event writer in the tools and the lost-items script first, the skill last; the
skill then only says how to read the board.

### What is tracked

The user, 2026-12-09: "I think i liked our previous sort of board: mapedits, fixes, requests counts with stats / open,
in work, handed over, tested, closed, acceptance / Topics are separated into: tracks, topics in tracks, then: slices,
tickets / then some small stray tickets, like single fixes, small features, etc / Roadmap - big topics aligned, may be
even on dates / We need prioritiesd assigned to topics / Then we have sessions or agents who handle topics and lead
them. / Then we have coordinator, usually, who mainly cares for landing and baking and assigning resources - bakes,
landings, screenshots. We have machines, where this tasks may run / And we have the actual bake, landing, tests
running etc."

- **Counts** of map edits, fixes, features, perf tickets and players' requests by state. The states are the existing
  pipeline stages (fixing, gate, package, baking, shots, live, user) with open and closed at the ends; the user's
  columns are views of them, never a second set.
- **Track > topic > slice > ticket.** A topic is a record of its own with a priority, a lead session and a state; a
  ticket names its topic; a ticket without one is a stray. The user, 2026-12-09, on topics as records with the goals
  and roadmap pages generated from them: "yes! This was an ephimeral comncept we transfered from context to context,
  from handover to handover."
- **The stage belongs to the slice** (a branch at a SHA), not to the ticket: one ticket may have a slice landed, one
  in the gate and one in work; the ticket's state follows from its slices.
- **Roadmap**: tracks and topics in order, with dates where the user sets them, generated from the topic records.
- **Sessions**: name, machine, role, the topics each leads, heartbeat, how full its context is.
- **Hand-overs of a session** (the user: "we forgot handovers, i guess"): the state note a session writes at a clean
  point or before it ends is an event on its topic, so the next session of the topic starts from the board, not from
  a file in one machine's storage.
- **The coordinator's side**: who holds the role, the landing queue, each package and what it holds, branches a
  package dropped, resource requests (a bake, a capture, a landing slot) asked and not yet granted.
- **Machines**: online or not, free memory and disk, the last sweep, the jobs running (bake, landing, gates, tests).

Added on the user's "Have i lost something?" (agreed, 2026-12-09: "Agreed on all points of what is missing"):

1. What waits on the user, as the first block: open questions, design decisions, looks, acceptance, spend approvals.
2. Hand-overs in flight: a PLEASE LAND without an answer, the queue, the packages, the dropped branches.
3. Three kinds of tested, kept apart: the gate passed, picture-verified after the landing, accepted by the user.
4. Lost items (design point 4).
5. Health of main and of the release: red tests on main, the last nightly verifier, what main holds that the
   published release does not.
6. Resource requests waiting for the coordinator.
7. Money and limits: API and model-generation spend per topic, the usage slot.
8. Machine health.
9. Model requests: ordered, generated, reviewed, placed.
10. What changed since the user last looked, from the event log.

Fact and owner: new rows with the build: the live state of a ticket (owner: the state store's event writer), a
topic's priority and lead (owner: the topic record). The stage fields in the records on main and the hand-written
goals and roadmap pages lose their writers in the same branches.

## Acceptance

- One command prints the board on any machine without the test machine being up; the same data is a page the user
  opens on a phone.
- A stage change made by a tool is on the board without any agent writing it; a session that stops sending its
  heartbeat shows as gone, and its tickets show as lost.
- The lost-items report names every pushed branch that is neither landed nor in a hand-over.
- A message between sessions or machines shows as unread until its receiver acknowledges it.
- No fact has two writers: the live fields are gone from the records on main; goals and roadmap are generated.

## Validation

Unit tests for the event fold (the state of a ticket, a slice, a session from its events) and for each lost-items
rule; the quick gate for the tools that gain an event; one day of real use on both machines before the old channel
and the status script are removed.

## Decisions and evidence

- The decision changes how tickets are kept and judged: its ADR lands with the first building branch (number
  reserved then).
- Open, for the third step, not the first slice (the user, 2026-12-09): how the phone reaches the page (the VPN or
  Tailscale) and how its buttons write to the state repository; whether a scheduled cloud job may read the private
  repositories.
- Beads was considered and not taken (the user asked "shall we move to beads after all? Or adapt similar approach,
  that ticket state is on parallel branch in git?"): judged from memory, not from a trial.

## Handoff / resume

Updated 2026-12-12. The communications and status-page changes were committed as `56599500bf` on `feat/codex-status-board`.

The user asked to “fix the status tool - improve the UI a bit, add our communication board with questions, status
reports and responses!” [ADR 0340](../../../adr/archive/0340-status-questions-reports-and-replies-share-the-message-log.md)
records how the existing message events carry questions, answers and replies. The page and `comms` show open questions,
status reports and threaded responses. The inbox shows questions addressed to the session until answered and replies
until acknowledged or aged out.

Findings from the live store and rendered page, with fixes:

- The first page load closed its own question panel, and exports attempted to fetch the server root. Questions now
  render open at the top. The served page refreshes with HTML and can be paused while reading. Exports are snapshots.
- The acceptance parser counted a question section containing only `None.` as a question. It reads that as empty.
  The board also counted every generic blocker as a decision for the user. It now uses the decision status or the
  explicit user-blocking field and counts each ticket once in the heading.
- The job runner writes a session record matched to that run's job record. The snapshot uses matching owner and wait
  records and skips malformed queue records. Live listings exclude stale machine snapshots.
- The slot bar counted Godot processes as occupied slots. Occupancy now comes from the slot locks, with process
  counts and recorded memory charges shown separately.
- Session cards printed ticket IDs twice and missed compact branch ticket IDs. They now use the same ticket
  identification as the queue. Queue entries retain the recorded command and use compact columns and relative times.
- A package could occupy two recent landing rows because both the package and its inner landing command recorded
  the same commit. The recent list uses the package event once and omits dropped branches. The graph recognizes
  named merges in both the ordinary and release formats, and labels the count as named branches.
- The live store had notes and broadcasts that never appeared together, and Codex messages lacked a distinct
  author when the environment also carried a Claude session. Reports now share a feed, and writes name the Codex thread
  when it is present.

Initial validation passed 63 status tests and 6 acceptance question tests. The real store was read with `--no-fetch`.
The HTTP tests exercise refresh and routing through a loopback server and use an in-memory connection if binding
is blocked by permissions.

## Slice 1 (2026-12-09, branch feat/status-board-583)

The user, 2026-12-09: "GO on, do all the things you need. Just make sure other sessions here get notified about the
switch, when needed,".

Done:
- The state repository indemma-status (private), cloned beside the checkout by `tools/status.py setup`.
- `tools/status_store.py`: events per machine and day, machine snapshots, sync; a tool in a repository that is not the
  project's writes nothing.
- Events written by the quick gate, the hand-over check, `task_index.py stage|set|new`, the landing queue, each
  package step and the landing.
- `tools/status.py beat`: the machine snapshot (sessions, memory, disk, jobs, package, queue, worktrees), called by
  the SessionStart and Stop hooks; `hello` for a session's role and topics.
- `tools/status.py board` and `lost`: the blocks and the five lost-items rules of docs/manual/status-board.md, the
  records read from origin/main.
- ADR 0306, the manual page, two rows in the facts registry, a line in skill indemma-start-session.

Not in this slice (each its own slice, in this order): comms as events with an ack (design point 5); the live fields
out of the records on main (point 1); topics as records with generated goals and roadmap; session hand-over notes as
events; health of main and the release, resource requests, money, model requests on the board; the page (step 2);
phone access (step 3); the skill.

First findings of the lost-items report on the day it was built: 84 unlanded branches silent for over a day, 130
tickets at `fixing` or `gate` whose branch is landed, gone or named nowhere, 3 worktrees with old uncommitted files.
They are the first job for the board's readers, not for this slice.

## Slice 2 (2026-12-09, branch feat/status-comms-583, on top of slice 1)

The user, 2026-12-09, asked whether the work can go on before slice 1 lands: "Can you continue without this landing?"

Done (design point 5):
- `tools/status.py say --to=WHO [--about=ID] TEXT`, `inbox`, `ack ID...|--all`: a `message` event with an id and an
  `ack` event naming the ids read. A receiver is a session's name, a role, a machine or `all`.
- `tools/status_messages.py`: who a message reaches, when it is read (the first ack; per session for `all`), the
  unanswered rule (addressed, no ack, half an hour).
- The hooks print the session's unread messages (SessionStart and the new UserPromptSubmit hook), so no watcher is
  needed; the hook takes its session from the hook's input when the environment does not name it.
- The board's "lost?" block lists the unanswered messages.

Not done: the channel between the machines and SendMessage are not removed; that waits for a day of use on both
machines (Validation above).

## Slice 3 (2026-12-09, branch feat/status-notes-583, on top of slice 2)

Done (the user: "we forgot handovers, i guess"): `tools/status.py note --topic=TOPIC TEXT` writes a session's state
note as an event and `notes [TOPIC]` reads it back; the board has a "topics" block with each topic's lead sessions
(from `hello`) and last note. Topics are still names in events, not records; that is the topics slice.

## Slice 4 (2026-12-09, branch feat/status-page-583, on top of slice 3)

The user, 2026-12-09, on the per-prompt hook of slice 2: "FIne with me. Is that cost per prompt in time only or in
tokens too?" and, told it costs the unread lines with every prompt until acknowledged, "Sounds ok to me, lets try it
this way". Asked "Shall I pull the page forward and start it now?": "Yes".

Done (step 2, read-only): `tools/status.py page` serves the board's blocks as a page on the machine itself
(127.0.0.1:8583) or writes it once (`--out`); `tools/status_page.py`; the board's text and the page come from the same
blocks. Not done: the buttons (ack, take this, land this); a host that is not the test machine alone; phone access
(step 3; the user asked about ssh with a key from the phone, a port forward fits the page as built).

## Slice 5 (2026-12-09, branch feat/status-graph-583, on top of slice 4)

The user, 2026-12-09: "Ok, can we make it more ... graphical? Tickets, tracks and landings i think are most important".

Done: the page draws tiles, the tickets in flight by kind and phase (four phases, each a view of the pipeline stages),
the tracks and topics with every named ticket's stage, and the branches landed per day with the last packages. Tracks
are read from the tables of docs/plan/goals.md until topics are records; landings from main's first-parent history.
Not checked: the page was not looked at in a browser by its builder (none on the test machine); the user's look is
the first.

## Slice 6 (2026-12-09, branch feat/status-page2-583)

The user's look at the page, 2026-12-09: "it loads, i like tickets in flight"; tracks and topics "somehow very packed";
"I'd like to be able to open some topic up, see the fickets in the actual slices&tickets waterfall or gant diagram
like representation, with may be more data (title) on tickets and tool tips or click opening up additional info on the
ticket - prio, when was it created, dependencies, short description of the goal"; "some graphical representation of
what coordinator has on his hand ... Sort of glass with packet stuff ... Put it on the right side of the tracks and
topics"; "Branches landed needs a bit more info ... small condensed changelog with ticket ID's"; "Can we sort out all
the \"waits on you\" tickets?"; the tickets text block "i think its a dup"; "Machines needs a bit more graphics love,
may be on the very top ... CPU, RAM, DISK, with alerts and clean uo button for disk and coordinator order"; and "What i
lack is probably sessions - how many open, where, idle or working, current and following tickets".

Done: the machine strip, the waits-on-you list with the questions, topics that open into ticket lanes and ticket
details, a range on the goals page read as each ticket, the landing glass beside the tracks, the sessions block, the
landings with changelog lines and tickets, the duplicate text blocks removed.

Not done, each needs the page to write (the buttons step): answering a question from the page, a clean-up button and
an order to the coordinator. A session's following tickets are not known to any tool yet; the card shows its role, its
last event and its last state note. Landings read from history are matched to their changelog line by time and can be
off by one landing. The topic list itself waits for the user's answer (the proposal of 2026-12-09) and for tickets
that name their topic.

## Track archive (2026-12-14)

The user requested a Done or Archive subfolder in every track. ADR 0358 records the decision.
The status page groups final records under Done / Archive automatically, including in topics,
and keeps reopened records active. Existing final statuses remain the only closure rule.
The main-track audit found that landing notes and record stages differ: PERF.99 has landed
but its record is open; UX records still include shots and gate stages; bake records remain
open or fixing. These were reported without closing tickets on landing evidence alone.

Validation: the 66 existing status board/page tests pass. A rendered-view check covered
done and superseded placement, active records, empty archives, nested topics and reopening.
The full landing gate waits outside the queue until the active baseline package finishes.

## Gap found 2026-12-22

A request addressed to a session that has ended can be resolved only by its sender, the coordinator or the user; a session that took over the same name or topic is refused. About 230 old requests piled up this way. Proposal: the current holder of the recipient's topic may resolve too.
