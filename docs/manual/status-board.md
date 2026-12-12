---
status: current
checked: 2026-12-12
---
# The status board

Where things stand, for the user and for every session: `tools/status.py board`. Decided in
[ADR 0306](../adr/0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md); the ticket is FEAT.583.

## Reading it

    tools/status.py board              the whole board
    tools/status.py lost               the lost items alone, 30 rows each

The board fetches origin and the state store first (`--no-fetch` skips both). Its blocks:

- **waits on you**: tickets with an open question, tickets at stage `user`, tickets that need a decision.
- **tickets**: map edits, fixes, features and perf tickets by pipeline stage; in flight are only tickets with a stage, an open ticket without one is *not started* (its own grey column), read from the records on origin/main.
  The three kinds of tested are three columns: `package` (the gate passed), `user` (picture-verified after the
  landing), `closed` (accepted).
- **machines**: each machine's last snapshot (its place, memory, disk, the running package, the queue, the recorded jobs).
- **landings and queue**: three parts, in this order (the user, 2026-12-10: "first waiting then in progress and then
  landed"). *In progress*: each recorded job running now (a package is its `package-NAME`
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
- **sessions**: one entry per session (below).

The user removed the blocks *slices in flight*, *topics led by a session*, *lost?* and *since* from the board on
2026-12-10; the lost items stay behind `tools/status.py lost`.

### A session's entry

The user, 2026-12-10: "main topic, then ticket and description, and size of backlog, i.e. 2-3 items + how many more in
the backlog. Clicking on session opens up complete backlog." Each fact is read where it is already recorded:

- **name and machine**: the machine's snapshot. Its place is *the test machine* where `TEST_HOST` is empty in
  machine.conf, else *the edit machine* (the rule `tools/finds.py` uses), written as `place` by `beat`.
- **topic**: the topics of the session's `hello`; else the goals page's tracks whose Who or Owner names the session.
- **now**: the ticket of the session's last event with a ticket or branch, with its record's title.
- **backlog**: the open tickets (not closed) whose record `owner` names the session, and the open tickets of the tracks
  whose Who names it; by priority, then stage. No record field names a session, so the link is by name: lower case,
  without the words *session*, *track* and *the*; a Who cell splits at `;`, `,` and *and*, drops parentheses, and keeps
  what follows a colon (`bake: Bake reshaping` names *Bake reshaping*). The text shows 3 and `+N more`; on the page the
  card shows 3 and opens into the whole backlog, the last event, the note, the role and the folder.
- Anything not recorded reads `unknown`.

Which sessions are listed: `beat` writes only the sessions whose working folder lies under a folder named `mume`,
`mume3d*` or `indemma*` (`status_store.ours`), on every machine; the edit machine's other work stays off the board.

## The page

    tools/status.py open [--browser]                    the one-liner: serve it in the background if it is not running, print the URL
    tools/status.py page [--port=N] [--bind=ADDRESS]    serve it in the foreground; default 127.0.0.1:8583
    tools/status.py page --out=FILE                     write it once (no buttons)

On the laptop: `tools/status.py open --browser` (in any Indemma checkout) starts the server if nothing listens on port
8583, prints http://127.0.0.1:8583/ and opens it in the default browser; without `--browser` it opens no window. The server
keeps running after the command ends; its log is `<storage>/status-page.log`.

Drawn, from the top: a strip per machine (its place, load, memory, disk and Godot slots, with an alert when memory or disk is short
or the machine is silent, and what occupies it: each running Godot as tests, screenshots, bake, import or game, the
recorded jobs, the package, the queue and the worktrees with changed files, behind a click); tiles with the main counts; what waits on the user, with each question's text; the tickets in
flight by kind and phase; landings and queue (waiting, in progress, the last
5 landed, as in the board block; each item's left edge shows its kind: bake orange, landing blue, screenshots
purple, tests teal, other grey; waiting items in italics); the sessions as in the board block, each opening into
its whole backlog; the tracks and topics of docs/plan/goals.md, each opening into its tickets on a 60-day line, each
ticket opening into its priority, stage, creation date, owner, slices and goal; the branches landed per day and the last landings, each opening into its
changelog lines, branches and tickets, read from main's history. It fills the window and reloads every 15 seconds (a countdown shows when, what was opened stays open, and
Refresh now reads everything again at once). The machine it runs on is read live at each reload; tickets, branches
and the other machines are read at most once a minute and collects at most once
a minute. It listens on this machine alone by default. From another device, forward the port over ssh
(`ssh -L 8583:127.0.0.1:8583 HOST`, then open http://127.0.0.1:8583/ there); `--bind` opens it to a network and is
for a private one only, since the page has no login. Long runs go through `tools/job.sh start status-page -- ...`.

## Acceptance on the page

The block *waits on you* is the user's acceptance view ([ADR 0340](../adr/0340-the-status-page-takes-the-user-s-acceptance-clicks-are-events-records.md)):

- **To look at and accept**: each ticket at stage `user`: title, the request's words, the last hand-over note (the record's
  `stage_note`), the pictures kept with it (the player's request picture and the pictures a verifier passed) as thumbnails.
  A click enlarges one; the arrow keys move between the ticket's pictures, Esc closes. Buttons *Accept* and *Not yet*
  (the note is required for *Not yet*). Pictures are read from this machine's `keep/`; a name it lacks is fetched once over
  `ssh TEST_HOST` (from `../keep/` beside the test machine's checkout) and cached in `<storage>/status-pictures`.
- **Questions and decisions**: each open question of a record (`## Question for the user`), and each ticket blocked on a
  decision: the text, the recommended option (the sentence that says *recommend*), an input and the buttons *You decide*,
  *Submit* and *Do not understand, let's talk*.
- The page does not reload while an input holds text or a picture is open. A click already made shows in place of its buttons.

What a click writes (an event of the state store, addressed to the ticket's owner, else `coordinator`):

| Click | Event | Also |
|---|---|---|
| Submit | `answered` (ticket, question, text, who=user) | |
| You decide | `delegated` | a message to the coordinator: decide it and record it as the coordinator's call |
| Do not understand | `talk` | a message to the owner and to the coordinator: explain it in plain words in the chat |
| Accept, Not yet | `verdict` (`accepted`, `not yet`) | a results file `<storage>/acceptance/DAY-HHMM.json` for `tools/accept.py apply` (Done, Broken with the note) |

A session reads them with `tools/status.py answers` (unread ones; `ack ID` when acted on); they also show in the inbox and
in the hook's output. A record changes only through `tools/accept.py apply` on a branch the coordinator lands (skill
indemma-acceptance): the page never edits a record. Safety: the server is bound to 127.0.0.1; a post needs the token the
page carries, a Host and Origin of this server and a JSON body; pictures are asked for by ticket and number.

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
    tools/status.py answers                           the user's unread answers, decisions left to you and verdicts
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
| `answered`, `delegated`, `talk`, `verdict` | the status page, on the user's click | the ticket, the question, the user's words, the owner it is addressed to |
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
