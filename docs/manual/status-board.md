---
status: current
checked: 2026-12-12
---
# The status board

Run `tools/status.py board` to see where things stand. FEAT.583 follows
[ADR 0306](../adr/0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md) and
[ADR 0340](../adr/0340-status-questions-reports-and-replies-share-the-message-log.md).

## Reading it

    tools/status.py board              the whole board
    tools/status.py lost               the lost items alone, 30 rows each

The board fetches origin and the state store first (`--no-fetch` skips both). Its blocks:

- **waits on you** includes questions from sessions addressed to `user` or `all`, tickets with open questions,
  tickets at stage `user`, and tickets with `needs-decision` or an explicit `blocked_on: user` marker. A ticket
  question section with only `None.` is empty.
- **tickets**: map edits, fixes, features and perf tickets by pipeline stage; in flight are only tickets with a stage, an open ticket without one is *not started* (its own grey column), read from the records on origin/main.
  The three kinds of tested are three columns: `package` (the gate passed), `user` (picture-verified after the
  landing), `closed` (accepted).
- **machines**: each machine's last snapshot (its place, memory, disk, the running package, the queue, the recorded jobs).
- **landings and queue**: three parts, in this order (the user, 2026-12-10: "first waiting then in progress and then
  landed"). *In progress*: each recorded job running now (a package is its `package-NAME`
  job), longest first, with how long it runs. *Waiting*: jobs waiting in the machine's job queue (`job.sh --when-free`),
  queued packages (`landing-queue.txt`, with the `queue` event that put them there) and branches whose hand-over check
  passed that nobody took, longest first, with how long they wait. *Landed* shows the last five distinct commits,
  newest first. A package's `LANDED` event supplies its branches and excludes dropped branches. Entries show the
  session, tickets and track when recorded, and the kind from the command (`bake`: land_package, release and preview
  or props bakes; `landing`: land.sh or a hand-over; `tests`: quick_gate, run_all, unittest; `screenshots`: capture,
  verify_tickets; else `other`), its tickets (ids in the command or branch, `fix1037-...` read as FIX.1037, and the
  tickets the branch's events named), the first ticket's title from its record, and its track: the goal or topic row of
  docs/plan/goals.md that lists the ticket, else `bake track` when docs/plan/bake-track.md names it, else `none`.
  The job runner writes `<storage>/jobs/NAME.who` with the PID, kernel start time and start second from `NAME.job`,
  followed by the session ID and worktree name on separate lines. The file is empty outside a session. The snapshot
  checks the shared start fields before reading attribution and reads wait state from `<storage>/jobs/queue/NAME`.
  Machine snapshots more than 30 minutes old are marked stale and excluded from live job, queue and session listings.
- **sessions**: one entry per session (below).

The user removed the blocks *slices in flight*, *topics led by a session*, *lost?* and *since* from the board on
2026-12-10; the lost items stay behind `tools/status.py lost`.

### A session's entry

The user, 2026-12-10: "main topic, then ticket and description, and size of backlog, i.e. 2-3 items + how many more in
the backlog. Clicking on session opens up complete backlog." Each fact is read where it is already recorded:

- **name and machine**: the machine's snapshot. Its place is *the test machine* where `TEST_HOST` is empty in
  machine.conf, else *the edit machine* (the rule `tools/finds.py` uses), written as `place` by `beat`.
- **topic**: the topics of the session's `hello`; else the goals page's tracks whose Who or Owner names the session.
- **now** shows the ticket named by the session's last ticket or branch event, with its title when the record is available.
  A branch with no ticket ID is shown by name.
- **backlog**: the open tickets (not closed) whose record `owner` names the session, and the open tickets of the tracks
  whose Who names it; by priority, then stage. No record field names a session, so the link is by name: lower case,
  without the words *session*, *track* and *the*; a Who cell splits at `;`, `,` and *and*, drops parentheses, and keeps
  what follows a colon (`bake: Bake reshaping` names *Bake reshaping*). The text shows 3 and `+N more`; on the page the
  card shows 3 and opens into the whole backlog, the last event, the note, the role and the folder.
- Anything not recorded reads `unknown`.

Which sessions are listed: `beat` writes only the sessions whose working folder lies under a folder named `mume`,
`mume3d*` or `indemma*` (`status_store.ours`), on every machine; the edit machine's other work stays off the board.

## The page

    tools/status.py page [--port=N] [--bind=ADDRESS] [--no-fetch]
    tools/status.py page --out=FILE [--no-fetch]

The page starts with open communication questions and ticket reviews or decisions. It shows recent status reports,
answered questions and message threads alongside ticket counts. The tracks and topics open into their tickets on a
60-day timeline. The queue lists waiting, running and landed work. Machine cards report load, memory, disk and the
slot locks held, with Godot processes listed separately. Session cards open into their backlogs. The landings chart
counts branches named in main's merge history and shows the associated changelog and ticket references.

The read-only page uses relative times. When served, it refreshes every 15 seconds. Use **Pause** while reading an
expanded thread and **Resume** to restore automatic refresh. **Refresh now** reads everything again immediately.
Automatic requests read the machine serving the page live and reuse the wider board for up to a minute. An exported
page is a self-contained snapshot. Run the command with `--no-fetch` to read local data without syncing either
repository.

The server listens on 127.0.0.1:8583 by default. From another device, forward the port over ssh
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

## Communications

    tools/status.py comms [--no-fetch] [--topic=TOPIC] [--session=WHO]
    tools/status.py say --to=WHO [--topic=TOPIC] [--about=ID] TEXT
    tools/status.py ask --to=user --options='Publish|Wait' --topic=release "Ship today?"
    tools/status.py answer ID TEXT
    tools/status.py reply ID TEXT
    tools/status.py inbox
    tools/status.py ack ID... | --all

A session receives messages addressed to its name, full or short session ID, latest `hello` role, machine or `all`.
Use `--to=user` to address the person running the tool from a terminal outside a session. Their operating-system
login appears on their answer. A question can include pipe-separated options, with the recommended choice first.
The recipient can answer in free text or use `reply` to ask for clarification while keeping the question open.
An answer records the sender and time and closes the question. If two machines answer before syncing, the first
answer in event order closes it and both responses are shown.

Use the printed ID to reply to a message, note, question or response. When replying to someone else, the reply goes
to that entry's author. A follow-up to your own entry goes to its original audience, which is `all` for status notes.
`inbox` and the session hooks show addressed
open questions until answered and unread messages or replies for seven days. A directed message is read after its
first acknowledgement. Broadcasts are acknowledged per session. `ack` records reading and leaves a question open.
The `lost` command lists directed questions that have awaited an answer for half an hour and directed messages,
answers and replies that have awaited acknowledgment for the same time.

`comms` and the page show open questions first, then status reports with their topic and sender, newest first.
Answered questions and addressed messages with responses keep their conversation history. `comms` can filter
entries by topic or sender, including the responses to every matching entry. Use `--no-fetch` for the local store.

The channel between the machines (`tools/channel.sh`) and SendMessage stay in use until these have run for a day on
both machines.

## State notes of a session

    tools/status.py note --topic=TOPIC [--about=ID] TEXT
    tools/status.py notes [TOPIC]

A session writes its state note (what is done, what is next, what blocks) at a clean point and before it ends; the
next session reads it with `tools/status.py notes TOPIC`. State notes and `say --to=all` broadcasts appear together
as status reports. Broadcasts use `--topic` when supplied, then `--about`, then General.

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
| `message` | `say`, `ask`, `answer`, `reply` | receiver, text and ID, plus a question's options or a response's parent ID |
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
