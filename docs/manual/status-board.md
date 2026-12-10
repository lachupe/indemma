---
status: current
checked: 2026-12-09
---
# The status board

Where things stand, for the user and for every session: `tools/status.py board`. Decided in
[ADR 0306](../adr/0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md); the ticket is FEAT.583.

## Reading it

    tools/status.py board              the whole board, and what happened since you last ran it
    tools/status.py board --since=8    the same, with the events of the last 8 hours
    tools/status.py lost               the lost items alone, 30 rows each

The board fetches origin and the state store first (`--no-fetch` skips both). Its blocks:

- **waits on you**: tickets with an open question, tickets at stage `user`, tickets that need a decision.
- **tickets**: map edits, fixes, features and perf tickets by pipeline stage, read from the records on origin/main.
  The three kinds of tested are three columns: `package` (the gate passed), `user` (picture-verified after the
  landing), `closed` (accepted).
- **slices in flight**: every unlanded branch a tool has touched, with its last gate, hand-over check, queue line and
  package step, and the tickets staged from it.
- **machines and sessions**: each machine's last snapshot (memory, disk, the running package, the queue, the recorded
  jobs) and the sessions alive on it, with the role and topics a session gave.
- **landings and queue**: three parts. *In progress*: each recorded job running now (a package is its `package-NAME`
  job), longest first, with how long it runs. *Waiting*: jobs waiting in the machine's job queue (`job.sh --when-free`),
  queued packages (`landing-queue.txt`, with the `queue` event that put them there) and branches whose hand-over check
  passed that nobody took, longest first, with how long they wait. *Landed*: the last 5 landings (`landed` and package
  `LANDED` events), newest first. Each item names the session that sent it (`unknown` for a job recorded before
  `NAME.who` existed or started outside a session), its kind from the command (`bake`: land_package, release and preview
  or props bakes; `landing`: land.sh or a hand-over; `tests`: quick_gate, run_all, unittest; `screenshots`: capture,
  verify_tickets; else `other`), its tickets (ids in the command or branch, `fix1037-...` read as FIX.1037, and the
  tickets the branch's events named), the first ticket's title from its record, and its track: the goal or topic row of
  docs/plan/goals.md that lists the ticket, else `bake track` when docs/plan/bake-track.md names it, else `none`.
  The session and folder of a job are written by `tools/lib/job.sh` into `<storage>/jobs/NAME.who` as it starts.
- **lost?**: see below.
- **since**: the events since the last look.

## The page

    tools/status.py page [--port=N] [--bind=ADDRESS]    serve it; default 127.0.0.1:8583
    tools/status.py page --out=FILE                     write it once

Drawn, from the top: a strip per machine (load, memory, disk and Godot slots, with an alert when memory or disk is short
or the machine is silent, and what occupies it: each running Godot as tests, screenshots, bake, import or game, the
recorded jobs and the package); tiles with the main counts; what waits on the user, with each question's text; the tickets in
flight by kind and phase; the tracks and topics of docs/plan/goals.md, each opening into its tickets on a 60-day line,
each ticket opening into its priority, stage, creation date, owner, slices and goal; landings and queue (in progress, waiting, the last
5 landed, as in the board block; each item's left edge shows its kind: bake orange, landing blue, screenshots
purple, tests teal, other grey; waiting items in italics); the sessions with their role and last event; the
branches landed per day and the last landings with their changelog lines and tickets, read from main's history.
Below, the board's remaining text blocks. Read-only; it fills the window and reloads every 15 seconds (a countdown shows when, what was opened stays open, and
Refresh now reads everything again at once). The machine it runs on is read live at each reload; tickets, branches
and the other machines are read at most once a minute and collects at most once
a minute. It listens on this machine alone by default. From another device, forward the port over ssh
(`ssh -L 8583:127.0.0.1:8583 HOST`, then open http://127.0.0.1:8583/ there); `--bind` opens it to a network and is
for a private one only, since the page has no login. Long runs go through `tools/job.sh start status-page -- ...`.

## The lost items

| Line | Rule |
|---|---|
| ready, not taken | the hand-over check passed on the branch's present commit over 2 hours ago, and no queue line or package names the branch since |
| silent branches | an unlanded branch on origin with no commit and no event for 24 hours, in no queue or package; those older than 30 days are only counted |
| tickets adrift | a ticket at stage `fixing` or `gate` that names no branch, or whose branch is landed or gone from origin, or silent for 3 days |
| dirty worktrees | a worktree with uncommitted tracked files whose last commit is over 24 hours old |
| silent machine | a machine whose last snapshot is over 30 minutes old |

## Messages

    tools/status.py say --to=WHO [--about=ID] TEXT    WHO: a session's name, a role, a machine or `all`
    tools/status.py inbox                             what this session has not acknowledged
    tools/status.py ack ID... | --all                 read; answer with `say` where an answer is due

A session answers to its name, the role of its last `hello`, its machine and `all`. A message to one receiver is read
by the first acknowledgement of a session it addresses; a message to `all` is read by each session for itself. The
hooks print a session's unread messages at its start and with every prompt until it acknowledges them, so a message
needs no watcher. A message leaves the inbox after seven days. The board lists under "lost?" every addressed message
nobody acknowledged for half an hour.

The channel between the machines (`tools/channel.sh`) and SendMessage stay in use until these have run for a day on
both machines.

## State notes of a session

    tools/status.py note --topic=TOPIC [--about=ID] TEXT
    tools/status.py notes [TOPIC]

A session writes its state note (what is done, what is next, what blocks) at a clean point and before it ends; the
next session of the topic reads `tools/status.py notes TOPIC` instead of a file in one machine's storage. The board's
"topics" block shows who leads each topic and its last note.

## Where the state lives

The state store is a clone of the private repository indemma-status beside the game's checkout
(`tools/status.py setup` clones it; `INDEMMA_STATUS_REPO` names another folder).

- `events/<machine>/<day>.jsonl`: one line per event, appended by that machine's tools.
- `machines/<machine>.json`: that machine's last snapshot.

Each write is committed there and pushed in the background; `tools/status.py sync` does it at once and says why
it failed. A machine writes only its own files, so a rebase on another machine's commits never conflicts.

## Who writes what

| Event | Written by | Says |
|---|---|---|
| `gate` | `tools/quick_gate.sh` | passed, failed or no slot, the seconds, whether a bake is needed |
| `handover` | `tools/handover_check.sh` | ok or refused, on which commit |
| `stage`, `status`, `ticket` | `tools/task_index.py stage`, `set`, `new` | the ticket and its new stage or status |
| `queue` | `tools/landing_queue.py add`, and when it starts a package | the package and its branches |
| `package` | `tools/land_package.sh`, each step | the package, the step, its branches |
| `landed` | `tools/land.sh` | the commit on main and the branch |
| `message` | `tools/status.py say --to=WHO TEXT` | the receiver, the words, an id |
| `ack` | `tools/status.py ack ID...` | the messages its session has read |
| `note` | `tools/status.py note --topic=TOPIC TEXT` | a session's state note on a topic |
| `hello` | a session, once: `tools/status.py hello --role=ROLE --topics=A,B` | its role and the topics it leads |

Every event carries the time, the machine, the session that ran the tool, and the branch and commit of the folder it
ran in. A tool run in a repository whose origin is not the project's writes nothing.

The snapshot is written by `tools/status.py beat`, which the session hooks call when a session starts, when the user
sends a prompt and when a turn ends (`tools/status.py setup --hooks` adds them to the settings of the folder the sessions start in); it writes at
most once in two minutes and lists the worktrees at most once in half an hour.

## A new machine

    tools/status.py setup --hooks
    tools/status.py beat --force
    tools/status.py board
