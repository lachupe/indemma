---
status: current
checked: 2026-12-15
---
# The status board

Run `tools/status.py board` to see where things stand. FEAT.583 follows
[ADR 0519](../adr/0519-records-live-on-the-ledger-branch-tools-write-every-state-and-pickup-n.md) and
[ADR 0516](../adr/0516-every-project-message-goes-on-the-board-to-one-session-and-wakes-its-r.md); the page's acceptance and
messages follow [ADR 0509](../adr/0509-the-board-page-the-user-s-clicks-are-events-and-each-list-means-one-th.md).

## Token usage

Open **Token usage** on the live board (`/usage`) and select a local calendar day. The page reads local counters
on demand. A run belongs to its start day. The coordinator totals cover Claude and Codex sessions matched by
board session ID. Dedicated Codex reviewers are counted separately. Reviews inside another session stay there.
New input includes cache writes. The total adds output once and shows cache reads separately.
Missing counters are excluded. The rate per landing divides measured coordinator tokens by distinct landed
commits attributed to those runs, including packages that finished later. A run without a landing can still
resolve issues. The external section estimates prepared prompts and imported replies from character counts.
The page never publishes transcript text or changes provider settings.
It carries the board's tabs, and **← Back to the board** returns to the tab you came from.

## Play tests

**Play tests** (`/play`) lists this machine's play sessions and follows one live: MUME's lines, the core's packages with the
state each changed, the client, the guard and the test's steps ([live-play.md](live-play.md)). It reads the sessions' records only.

## Persistent service and coordinator

Run `tools/status.py service status` and `tools/status.py coordinator status` at startup. The integrator installs the
landed tool with `tools/status.py service install --root=CHECKOUT`. This enables the user service and linger, so it
survives logout and starts at boot. `service start|restart|stop` controls it. `open` uses this service; it does not create
an unmanaged background server. `page --out=FILE` remains a static export. The default bind is loopback.
`GET /health` reports board process identity, latest synchronization and coordinator assignment/run state separately.
Use `journalctl --user -u indemma-status.service` for errors. Failed synchronization leaves stored data readable.

Each row under Waiting to land leads with what the job does now (baking with its bake step, testing, building,
taking screenshots, waiting for a named package or queue), then its tickets with priority, track and short title,
who runs it, how long it has run and how long such a job usually takes (past landings, packages with and without a
bake). Branch, commit, job and command sit under the row's details. A ticket id anywhere on the page opens
`/ticket/ID`: the record, its stage, branch, landing and board history.

The service runs from the coordinator's checkout, a locked worktree pinned to main (ADR 0398): `service install
--root=CHECKOUT` and `coordinator enable --root=CHECKOUT` name the same folder. To deploy a board change, move that
checkout to main and run `tools/status.py service restart`; no bake or landing has to end first. Jobs started with
`tools/job.sh` run in their own systemd user scope where the user manager lingers, so a restart never stops them. Jobs
started before that change stay in the service's group until they end.

The coordinator role is durable; the agent invocation is bounded. After handing off the human coordinator's work,
`tools/status.py coordinator enable --adapter=codex` explicitly assigns the service. It polls every 30 seconds,
waking the model for direct user or session messages, its own job endings and landing outcomes, explicit
retries and local bake cutoffs. Automated reminders stay in the inbox for the next run. Check deferred
reminders then. Queue activity and unchanged work stay quiet. A run is bounded to 20 minutes and leaves
long jobs detached. See ADR 0446.
Use `tools/status.py workers status --brief`, `coordinator status --brief` and `service status --brief`
for compact checks. Omit the flag for the full state. The coordinator reports the selected model and wake reason.
The run lock
prevents overlap. A failed/interrupted invocation is visible on the overview; inspect its journal and use
`coordinator retry` after fixing the cause. New work can also trigger another run. CLI credentials/model configuration
belong to the installed harness; service health alone does not prove that adapter works.

`coordinator pause` prevents future invocations; it does not kill a running one. Before assigning a human chat, pause
and wait for the reported current run to finish. Do not run a second coordinator on another host. The integrator's
service owns this assignment; discovered tabs and `hello --role=coordinator` cannot grant it.

For another harness, `coordinator enable --adapter=command --command='["executable","argument"]'` stores a local
argument array. The executable receives the bounded assignment on stdin, runs in the coordinator root with neutral
`INDEMMA_SESSION_ID`, `INDEMMA_SESSION_NAME`, `INDEMMA_HARNESS` and `INDEMMA_COORDINATOR_RUN`, and returns an exit
status. No shell is involved. Run logs and state live privately under the state checkout's Git metadata, not in message
history. Successful runs publish a short note, failed runs send a visible user alert. Legacy messages remain readable.

## Session and topic reports

Use `INDEMMA_SESSION_ID` for a generic harness; supported harness IDs are detected automatically. Optional
`INDEMMA_SESSION_NAME` is a stable readable name. At entry register with `hello --role=ROLE --topics=NAME` and
report `session --state=working --doing="…" --next="…" --blocked="…"`. States are working, waiting, blocked,
idle, closed and unknown. Report on changes and before pausing; `beat` refreshes activity without inventing work.
Discovery reads provider metadata only. An open Codex chat has unknown activity until a report or job confirms it.
Unconfirmed reports age after 30 minutes. A job can confirm activity; registration never grants landing authority.

`topic --topic=NAME --state=working --done="…" --doing="…" --next="…" --blocked="…"` publishes current progress;
topic states also include done. `handoff` remains the explicit change-of-lead/pause record. `brief --topic=NAME`
shows the handover and any newer current report. Tool reports cannot replace an agent's handover.

For an actionable message, use `say --request --to=coordinator "…"`; a hand-over says `PLEASE LAND BRANCH @ SHA` ([Landings](#landings)).
`ack ID` means read.
`resolve ID --state=working|blocked|done|superseded "Evidence"` updates its handling separately. The user can mark a
request handled on the page. Only the sender, recipient, designated coordinator or user can resolve it. Older messages
retain their meaning and history; the tool does not guess whether their text promises completion.

The overview holds four blocks: machine health and usage; ticket states for fix, perf, map edit and bake; the topics being worked on, one card per track and topic with
its tickets in work, their state (being coded, testing, waiting for a gate, waiting to land, baking, waits on the user)
and since when, four shown and the rest folded; and session counts by
machine and state. No session is named there and nothing blocked is listed. **For you** collects what needs your input:
questions from sessions, the tickets to look at, the questions to decide, and the blockers whose text says they wait on
the user. A click there refreshes that tab alone (`GET /foryou`); its pictures load as small thumbnails the browser keeps.
Topics includes your priority requests, active tickets and Done / Archive.

**Messages** holds the 15 latest conversations with their last two replies, and every conversation with an unread
message. **Search and older messages** fetches the rest 30 at a time (`GET /messages?q=TEXT&show=N`); the page itself
never carries the whole history. **For you** collects the tickets to look at and the questions to decide.

## Focus on a topic

On **Topics**, check **Needs your decision** for questions and acceptance links. **Working now** means a live
session or managed run. **Queued** links to a worker assignment. **Waiting on agents** covers current waits,
pending coordinator requests and worker reviews. **Inactive** means no current work is reported. A topic
appears in the first matching group and retains other signals on its card. Open priorities count unfinished
tickets by P0–P3. Expand **Report history** to read the last report and any earlier blockers it describes.

**Ready for pickup** shows independent, unassigned tickets in priority order. Use
`tools/status.py workers ready --topic="Stabilize"` for all ticket checks. Unfinished explicit dependencies
hold only the dependent ticket. **Track blocked** requires every remaining ticket to be held without current
work. **Pickup delayed** applies to a single coordinator request.
A goal pointing to “the list below” includes tickets from the matching numbered goal section up to the next heading.

Select a card on **Topics** or **Overview** to use the whole board area for that topic. The address
can be bookmarked. **All topics** returns to the list. Select a count to jump to a group. The latest
report and current sessions sit above the tickets named in the goals list. Within each group, higher
priorities appear first. Use P0–P3 on open tickets in the topics tab to request a priority change.

**Prioritize topic** asks the coordinator to advance the next eligible work on that topic. **Do next**
selects one ticket across the board. It takes precedence over topic preferences. These are one-time
requests. P0–P3 remain the controls for a lasting change to a ticket’s priority.

**Topics → Your priorities** shows open requests and their blockers. Select a request to return to its topic. **Withdraw** removes the preference and
leaves jobs already running intact. Withdraw the existing next ticket before selecting a different one.
The coordinator reports pickup or a blocker and verifies pickup before marking the request handled.
Handling a request leaves ticket completion and landing checks to the usual workflow.

The topic page opens with a timeline (FEAT.771), drawn only from ticket records, board events and git. One row per open
ticket that moved in the window, closest to landing first and the latest mover first within a step; the rest fold into
"No movement in this window". Each row has the plain title, the id small, and bars on a UTC axis (last 3 days or last 2
weeks, two days ahead; the switch needs no script). A solid bar is a step: Plan (record created to first pick-up), Build
(pick-up to the first run, gate run, review or hand-over; a HOLD or a refused hand-over starts it again, so every round is
drawn; a day with no commit and no event on the ticket's branch is pale), Look (first to last test or picture run),
Review, Gate (a run starts `seconds` before its event), Bake and landing (hand-over to the landing that holds the branch)
and Check (landed to done). A striped bar is waiting, with its reason in this order: an open question to the user, an
unfinished dependency, a queued run, a hand-over that needs a bake, a hand-over alone; a run that waited for a slot is
striped for that wait. A `?` lists what no record gives; the row stays empty there, nothing is guessed. Hover a bar for its
times and the event it comes from. Tickets landed inside the window fold into one line, and so do rows past the first twelve.
`tools/status.py timeline --topic=NAME [--days=N]` prints the same rows as text of at most 100 columns.

The events come from the tools that do the thing, never from a command to remember: `task_index.set_status` writes `status`
(done, superseded, parked, ...), `block` and `unblock` write `hold`, `ticket_review.record` writes the `review` verdict and
`status_providers start ... reviewer` the request, `status.py event landed` adds the landing's `branches` and `tickets` from
the merge commits, and the start of an outermost gate, test, picture, bake, landing or import run leaves a small file that the board's
beat turns into one `run` event (`status_run_records`, asked and started times; the end is not recorded, so Look ends at the
last run's start). Every write goes through `status_store.emit`, which never raises.
A branch with no ticket in any event is matched by its name, then by the ticket ids in the commit messages of the SHAs
its gate events name. A topic also holds the open tickets that no goals row lists when they are assigned to its track; only the topic page and `timeline`
use this, other counts keep the goals row alone. The page and the text end with how many gated branches no ticket claims.
A dependency links to its row if the ticket is in this topic. Outside dependencies show the recorded status when
known. A mention alone is not a dependency.

Ticket owners can add these optional lines to a ticket body, one per field. Hours are cumulative decimal
hours for the ticket. Update the existing value as work proceeds. Dates are inclusive.

    Depends on: FIX.1, FIX.2
    Schedule: 2026-12-15 to 2026-12-18
    Planned hours: 6
    Spent hours: 2.5

The board reads landed records. It shows how many tickets contributed hours and leaves missing values
unreported. Gate runtime sums recorded tests on branches linked to the topic, once per gate even when
several tickets share a branch. It is separate from spent hours.

## Addressing

A message goes to one session, a role or a machine (ADR 0411). A session name is pinned to that session's id when the
message is sent, and a name two live sessions hold is refused: send to one id from the list. Only the addressed session
can acknowledge a message pinned to it, and a reply goes to the asker's session. Roles (`coordinator`) and machines stay
group addresses. There are no broadcasts: `say --to=all` needs `--alert` and is only for a red main or a gate freeze.
Status and landing news go into a note (`tools/status.py note --topic=TOPIC TEXT`); news about a ticket or branch goes
to its owner session.

## Reading it

    tools/status.py brief                         ordered goals and valid topic names
    tools/status.py brief --topic="NAME"          current topic handover and ticket pointers
    tools/status.py brief ID                      local ticket, decisions and relevant handovers
    tools/status.py inbox --brief      directed messages and recent broadcasts, older broadcasts counted

Brief syncs the board for handovers (`--no-fetch` reads the local copy). For tickets it reads this checkout, using the board's Goal, Topic and Group tables. It follows ticket ADR references,
ADR headers naming the ticket and indexed replacements. Search by area too. Use plain `inbox` to read
older broadcasts before acknowledging them. A failed sync means only local messages are available.


    tools/status.py board              the whole board
    tools/status.py lost               the lost items alone, 30 rows each
    tools/status.py priorities [--apply]   the priorities the user set on the page that the records here lack; --apply writes them

The board fetches origin and the state store first (`--no-fetch` skips both). Its blocks:

- **waits on you** includes questions from sessions addressed to `user` or `all`, tickets with open questions,
  tickets at stage `user`, and tickets with `needs-decision` or an explicit `blocked_on: user` marker. A ticket
  question section with only `None.` is empty.
- **tickets**: map edits, fixes, features, perf and bake tickets by pipeline stage and assigned track; *Open* counts only records with status `open`, no stage and no track; *Assigned* counts status `open`, no stage and a track (the `track` field, a goals or bake-track listing, or the owner/assignment), with the *Assigned tickets* list grouped by track and its name beside each ticket; *Set aside* counts the stage-less ones that are parked, blocked or wait on review or verification, and under the table *Open tickets* lists the open unassigned tickets by priority (40 a kind, a priority choice on each row); in flight are only tickets with a stage, an open ticket without one is *not started* (its own grey column), read from the records on origin/main. Done and superseded stay done; blocked, needs-decision, needs-verification, needs-review and parked keep their status; assigned is derived and never saved as the record status.
  `package` means gated, `user` awaits acceptance, and `closed` includes proven and superseded records.
- **machines**: each machine's last snapshot (its place, memory, swap, disk, the running package, the queue, the recorded jobs).
- **Landings and queue** starts with the coordinator's line and the planned packages ([Landings](#landings)).
  *Waiting* shows handed-over branches in no plan and no package, longest first.
  Handovers that need a bake wait apart, under *Waiting for a bake*, with the next bake window (ADR 0421: 13:00 or
  22:00). Each handed-over or queued branch carries its landing kind: *needs bake*, *full bake (maybe)* (the bake
  pipeline or found's rules), *docs only* or *runtime code only*. `tools/landing_kind.py [BRANCH...]`
  decides it (FEAT.666, fact `landing.kind`) and says why; handover_check's line carries it as `LANDING:`.
  *In progress* shows running jobs and their elapsed times. *Job queue* lists queued packages and
  machine jobs waiting for the job queue separately. *Landed* shows the last five distinct commits,
  newest first. A package's `LANDED` event supplies its branches and excludes dropped branches. Entries show the
  session, tickets and track when recorded, and the kind from the command (`bake`: release and preview
  or props bakes; `landing`: land_package, land.sh or a hand-over; `gate`: quick_gate, rented.sh gate; `tests`: run_all, unittest; `screenshots`: capture,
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
Session and topic counts include working, waiting, blocked and idle sessions. A report expires after 30 minutes.
A running job can confirm activity. A live provider process reporting idle remains idle on a fresh machine snapshot.
Unconfirmed chats stay reachable from the message form.
An offline session whose last sign of life (its session file's last update, or its latest event on the board) is more than 36
hours old (`status_board.OFFLINE_HOURS`; the user: "Remove offline sessions or rather sessions offline for over 1.5 - 2
days") is left out of the ticket details, the text board and the send form's receivers; its messages stay in the threads.

**For you → Blocked on your input** lists only the alerts and blockers whose wording asks for the user's decision,
approval or acceptance (`needs_user` in `tools/status_overview.py`). Other service failures, lost contact, session and
topic blockers, blocked investigations and team waits (ticket requests between sessions, working sessions waiting on
another step and design checks) are not listed there or on the Overview; the service line, the machine cards and the
topic cards report their state. Decisions are under **Waits on you**. A silent edit machine with no recorded workload
appears offline under Machines. The diagnostic `lost` command still lists silent machines. Handover notes stay
on their topics.

## Respond to an alert

Under **For you → Blocked on your input**, open a line and choose **Mark seen** to record that you saw it.
It stays listed, folded, until the cause clears. This leaves the recipient’s inbox and the ticket state alone.
A changed blocker comes back as new.

Choose a current session or **Coordinator**, then **Send**. The board sends a tracked request with the
alert and source reference. The coordinator service checks its queue automatically. Other sessions receive the
request when they check in. The card shows the investigation status and update. The full conversation stays in
**Messages**. The assigned session should reply with evidence, clear the source if authorised and resolve the
investigation. If the cause remains, report the blocker and next action. Closing the investigation alone does
not clear a live condition.

## Coordinator run history

On the Arch service, open **Landings → Run log** beside a job or landing, or select a run ID under
**Coordinator runs**. Each report shows the run state, the final response when available and timestamped
board activity, including later updates from detached jobs. A finished run can leave a landing in progress.
Use the landing commit to confirm completion. Links use the recorded session, package or commit.
Older entries without that evidence have no link.

The loopback service reads the local board checkout’s `.git/coordinator/<run>.result` and board events.
Raw terminal logs in `.git/coordinator/<run>.log` stay on Arch and can contain sensitive command output.
Run history is local to that checkout. Static snapshots and standalone preview servers omit it.

## The page

    tools/status.py open [--browser]                    serve it in the background if nothing listens, print the URL
    tools/status.py page [--port=N] [--bind=ADDRESS] [--no-fetch]
    tools/status.py page --out=FILE [--no-fetch]        a snapshot: no buttons, no sending

`open` starts the server when nothing listens on port 8583, prints http://127.0.0.1:8583/ and, with `--browser`, opens
it in the default browser; the server keeps running after the command ends (its log is `<storage>/status-page.log`).

The page is in tabs; the address keeps the tab (`/#communication`), and a reload stays on it.
The live page also has a **Layout editor** button that starts `tools/layout_editor/server.py` on demand; nothing of
the editor sits on the board page itself.

Wherever a ticket is listed (Acceptance, the ticket rows of waits on you, the tickets of a track)
it shows a `#goto ROOM` chip for each room it names, the first 3 and a count (a click copies the command for the game;
the rooms are `tools/verify_tickets.py` `rooms_of`'s: the captured request's room, then the rooms of the title), and
the ticket's pictures as thumbnails that open the same enlarged view (the request picture and the latest passed
verification's, `finds.kept_names`). A session and the author of a message carry a tag for their machine, **laptop**
for the edit machine and **arch** for the test machine (`status_board.MACHINE_TAGS`, by the machine's role); what you
sent reads **you**.

| Tab | Shows |
|---|---|
| Overview (default) | machine cards, ticket states (fix, perf, map edit, bake), the topics being worked on, session counts |
| For you | questions from sessions (with an Answer button), each ticket at stage `user` with its pictures (click to enlarge; arrow keys, Esc), its hand-over note and Accept / Not yet; each ticket question or decision with its recommended option and You decide / Submit / Do not understand, let's talk; the blockers that wait on your input |
| Messages | every message, note, question and response of the board, newest first, as threads (from → to, topic, about, ID, time; long ones open with "more"); your unread ones marked "new", with "Mark N read"; **New message** and **Reply** open the send form in a window |
| Landings | the tickets table; two queues side by side: *Without a bake* (planned no-bake packages, then hand-overs, oldest first) and *Bake* in two parts, *Next bake* (the packages the coordinator planned with a bake, `tools/status.py plan --bake`) and *Waiting* (bake hand-overs in no planned package), stacked on a narrow screen; then the machines under *Machines · what is running where*, each with its stats, its card of runs (each slot and what holds it, what runs without a slot, what waits and for what) and the packages queued on it; then the landed list with its per-day chart and marks (the machine it landed on, branches, tickets, how long the package took from its first start, how often it failed and was resumed, pictures); branch activity and coordinator runs below |
| Topics | your priority requests, the tickets by stage, the tracks and topics of docs/plan/goals.md, each opening into active tickets on a 60-day line, a collapsible Done / Archive folder for finished tickets, and the ticket priorities |

Every track and topic has a Done / Archive folder, including when empty. Tickets whose record on main is `done` or
`superseded` appear there automatically; reopening a record returns it to the active list. The totals and progress bar
include both lists. A landed branch alone does not close a ticket; verification and acceptance still follow the record's
existing rules. This folder groups the view, without moving or copying ticket files.

Priority: the topics tab shows P0 P1 P2 P3 on ticket rows with the record's priority pressed; other views show the
priority as plain text. A click writes one `priority` event as the user, addressed to
the ticket's owner (the coordinator when it has none), which the owner reads with `tools/status.py answers`; the asked
priority is marked *pending* at once. The record stays the only source: a session runs `tools/status.py priorities
--apply`, which writes each pending request through `tools/task_index.py set ID --priority=PN`, published on the records
branch at once (ADR 0400). The mark stays while the record on the records branch still says what it said at the click and
goes once the write moved it (to the asked priority or, by a later call, another);
a click on the record's own priority takes a pending request back. Pick order follows the record: `task_index.py list`
and each session's backlog sort by it.

Sending: the form (a window opened by **New message**; Esc closes it and keeps what you typed) takes To (a session's name, a role, a machine or `all`; the list suggests the known ones), an optional
topic and about, and the text. Every entry on the served page carries its own reply field; a question waiting on you also has one button per option, **You decide** and **Already decided** (you answered it elsewhere; the asker looks up your answer), each sending the answer at once (the Answer button still opens the long form). Reply on an entry answers in its thread (the receiver is its author); Answer on a
question addressed to you closes it. The page writes these through `tools/status_messages.py` (post, respond, ack), the
functions `say`, `answer`, `reply` and `ack` use, with you as the author (`actor: user`), and the receiver reads them
with `tools/status.py inbox`. A click on the For you tab is an event (`answered`, `delegated`, `talk`, `verdict`)
addressed to the ticket's owner (the coordinator when it has none), read with `tools/status.py answers`; Accept and Not
yet also write a results file for `tools/accept.py apply`, the one path that changes a record.

### A session's transcript

The **transcript** link beside a job in Landings opens, in a new tab, `/session/<id>` (`tools/status_transcript.py`): the recent part of
that Claude Code session's transcript, the last 200 entries, newest at the bottom: your prompts, Claude's replies, a
message another session sent it, and each tool call as one folded line (name and a short input; a click shows the
result, cut at 800 characters). Thinking, signatures, hooks, system reminders and subagent work are not shown. The view
polls every 4 seconds (10 for a transcript read over ssh) and follows new lines while you are at the bottom; scrolled
up, it stays where you are. The box at the bottom sends the session a board message (the same `/say` post as the form);
the session's waiter wakes it (see "Waking a session"). **Open in Claude** links to
`https://claude.ai/code/<session_...>`, the Remote Control id the session's record holds (`bridgeSessionId`, carried in
the machine snapshot as `bridge`); there you can type a prompt that starts a turn.

Where it reads: the board names a session by its id, the uuid of its record in `~/.claude/sessions/`, and its transcript
is `projects/<folder>/<id>.jsonl` beside it. Only an id of a session on the board is served; the address never names a
file. A session of the machine serving the page is read from its last 4 MB; on the edit machine, a session of the test
machine is read over ssh through `TEST_HOST` (`tail` of the same file, 20 s timeout); the test machine has no way to the
edit machine, so there the view of an edit-machine session says it is not reachable. The view answers only a Host that
is `localhost` or an address with this port (as posts do), so a rebound name cannot read a transcript.

When served it refreshes every 15 seconds without reloading: it fetches the page and swaps only the sections that
changed, and keeps what you opened (every expandable part has an id made from what it shows), the tab, the scroll, the
focus and what you typed. While text is selected, a field has focus or holds text, or a picture is enlarged, it waits and
refreshes right after. What you opened also survives **Refresh now** and a reload. **Pause** stops it, **Resume**
restarts it, **Refresh now** reads everything again at once. The machine serving the page is read
live; tickets, branches and the other machines are reused for up to a minute.

The server listens on 127.0.0.1:8583 by default. It takes a post only with the token of the page it served, a Host that
is `localhost` or an address (never a name, so a rebound name is refused) with this server's port, an Origin (when the
browser sends one) of that Host, no cross-site fetch mark and one valid Content-Length of a JSON body; "mark read" takes
only your own unread messages; nothing in a message is run. From another device, forward the same port over ssh
(`ssh -L 8583:127.0.0.1:8583 HOST`, then open http://127.0.0.1:8583/ there; another local port is refused for posts). `--bind` opens it to a network and is for a
private one only, since the page has no login: anyone who reaches it can read every listed session's output, tool
results included. Long runs go through `tools/job.sh start status-page -- ...`.

## The lost items

| Line | Rule |
|---|---|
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
    tools/status.py answers            the user's unread answers, decisions left to you and verdicts from the page
    tools/status.py ack ID... | --all

A session receives messages addressed to its name, full or short session ID, latest `hello` role, machine or `all`.
Use `--to=user` to address the person running the tool from a terminal outside a session. Their operating-system
login appears on their answer. A question can include pipe-separated options, with the recommended choice first.
The recipient can answer in free text or use `reply` to ask for clarification while keeping the question open.
An answer records the sender and time and closes the question. If two machines answer before syncing, the first
answer in event order closes it and both responses are shown.

Answer a message with `reply ID TEXT` (a question with `answer ID TEXT`), never with a new `say` that names the ID in its text: only a reply joins the thread on the page's Communication tab, and a `say` starts a thread of its own. Use the printed ID to reply to a message, note, question or response. When replying to someone else, the reply goes
to that entry's author. A follow-up to your own entry goes to its original audience, which is `all` for status notes.
`inbox` shows addressed
open questions until answered and unread messages or replies for seven days. A directed message is read after its
first acknowledgement. Broadcasts are acknowledged per session. `ack` records reading and leaves a question open.
The `lost` command lists directed questions that have awaited an answer for half an hour and directed messages,
answers and replies that have awaited acknowledgment for the same time.

The page's Communication tab sends and reads the same entries (see "The page"). `comms` shows open questions first, then status reports with their topic and sender, newest first.
Answered questions and addressed messages with responses keep their conversation history. `comms` can filter
entries by topic or sender, including the responses to every matching entry. Use `--no-fetch` for the local store.

All project messages go through the board on either machine ([ADR 0516](../adr/0516-every-project-message-goes-on-the-board-to-one-session-and-wakes-its-r.md)).
The package tool records its steps and sends warnings and results to the coordinator. The gate reports
new failures on main, slots report stopped jobs and standalone acceptance reports saved verdicts to that role.
Capture start and finish are reports in Communication. Tools identify themselves even if launched by the recipient.
A missing board store produces a diagnostic. Check job logs or saved results for the outcome.
`tools/godot_slot.sh --package-wait` waits on the actual package lock before a capture.

## Waking a session

FEAT.608 ([ADR 0516](../adr/0516-every-project-message-goes-on-the-board-to-one-session-and-wakes-its-r.md)). The hooks
show the board only when a session takes a turn, and a session at its prompt takes none. So each session keeps a waiter:

    tools/status.py wait [--minutes=110]

It ends as soon as a message or question addressed to this session by name, role, machine or session id arrives (a
broadcast to `all` never ends it), prints it, and can wake hosts that support background completion. An idle Codex chat needs a new turn.
Check acknowledgement before relying on delivery.
Messages already unread when it started do not end it. After `--minutes` without one it prints `status: no message;
run the waiter again`. It checks every 20 seconds and pulls the state store at most once a minute per machine (a stamp
in the store's `.git`). Its record, `<store>/.git/waiters/<session>` (PID and the process's start time), tells the
hooks whether the session has a live waiter; a newer waiter for the same session makes the older one end.

- **A Claude session** starts it as a background command (`run_in_background`, timeout 7200000 ms) and starts it again
  each time it ends.
- **A session without background commands** (Neon/agy, Codex) runs `tools/status.py wait --minutes=5` between steps and
  never sleeps longer than 5 minutes in one command, so neither the board nor the user waits longer than that.

The hooks enforce it:

- **Turn start** (`SessionStart`, `UserPromptSubmit`): messages to this session first, in full; broadcasts of the
  last 6 hours in full; older unread broadcasts as one count line; then, when no waiter runs, the line that says to
  start one. Each broadcast is shown to a session once: the hook acknowledges it for that session (ADR 0411).
- **Turn end** (`Stop`): Claude Code shows a Stop hook's output to the model only when the hook blocks the stop, so
  `beat` blocks it, with the reason, when a message to this session is unread or no waiter runs. It never blocks a
  stop Claude Code is already continuing because of a Stop hook (`stop_hook_active`), so a session gets one reminder,
  not a loop. Broadcasts never block.
- **Runs the board starts** (workers and coordinator runs) carry `INDEMMA_WAKE=adapter`: the controller wakes
  them, so the hooks never ask them for a waiter. Claude workers get Bash with the file tools and run in auto
  permission mode; their limit is the 30-minute run time.

`say` and `ask` refuse a receiver no session holds now and list the ones that exist: each session's current name (the
machine snapshot's, else its latest event's), its latest `hello` role and its session id, for sessions seen in the last
36 hours, plus every machine, `all` and `user`. A session renamed since keeps no old name.

## Topic handover

Use one current handover per topic. At a pause, change of lead or context reset, the lead publishes a
short board note. Use the name from `tools/status.py brief`, including `coordinator` or `pictures` for those roles.

    tools/status.py handoff --topic="NAME" --about=ID --done="What changed and what passed" --next="One action" --blocked="None"

Omit `--about` when no ticket applies. The command records the author, time, branch and commit. Keep
the three fields together under 600 characters. Include any running job name and who needs to decide.
Workers keep evidence, omissions and original answers in the ticket and send branch readiness to the
coordinator. A topic handover grants no permission and changes no ticket stage.

Resume with `tools/status.py brief --topic="NAME"` or open Topics. `brief ID` also shows
the handovers of the ticket's listed topics. Verify the date, branch, request and latest decisions.
Ordinary progress notes (`tools/status.py note --topic="NAME" TEXT`) never displace a structured handover.
Until the first handover the brief labels the latest existing note as earlier context. Use `tools/status.py notes "NAME"`
for history only. Preserve old files as evidence. When taking over an older topic, move any still relevant
decision to its ticket or ADR once and publish the next action here. Do not maintain a separate handover file.

## Continuation and design checks

While dispatch is enabled, the Arch service checks progress locally. The first rollout starts watching
new events without replaying old questions. A user answer on a board question or a handover marked
`--continue` gets a coordinator follow-up after ten minutes without pickup. Use that flag only for an
unblocked next action. An ordinary handover can pause indefinitely. A working topic or session with a
next step and no progress gets a check after thirty minutes. Fresh activity, reported holds, outstanding
user questions and running jobs defer follow-up. Acknowledging an answer alone does not count as progress.
The coordinator verifies pickup or records a blocker. The service cannot force a desktop chat to resume.

After thirty minutes of reported work, a recently active registered session receives a Design checkpoint.
The service sends a separate request to an active registered advisor or to the coordinator for independent
review. Each reports evidence and the next step through `resolve ID --state=done "Evidence and next step"`.
If the work conflicts with the original goal, evidence is missing or the reviewer is involved, use
`resolve ID --state=blocked "Reason"`. Both reports stay on the board. A blocked check prevents handover
on its named branch until resolved with evidence. The coordinator can supersede an obsolete request after
confirming why it no longer applies. This does not terminate running processes or undo a landing.

Missing worker or advisor responses after ten minutes, or an objection, trigger one coordinator escalation
per review. The next interval begins after both reports pass. A review reminder alone cannot start a worker.

## Session reports for the user

From the exact pushed commit, before asking for landing, the author writes a short report.

```sh
tools/status.py report --topic="Improving visuals track" --tickets=FEAT.624,MAPEDIT.1367 \
  --change="Recorded how ridges should obscure valleys as the camera zooms out." \
  --effect="This is a design decision. The game still looks the same." \
  --remaining="Test the view across zoom levels and measure the bridge approaches." \
  --picture=MAPEDIT.1367:0
```

Name every affected ticket. Keep each answer within 200 characters. Use `--sha=COMMIT` for a late report
or correction. The latest submission by that session on that commit wins. A managed worker supplies its
summary in the final response and the integrating session verifies and submits it on the committed tip.
Pictures are optional. Choose a relevant ticket picture by zero-based index. The original request comes
first if present, followed by verified views. The author must have the picture locally. The selection binds to the recorded filename and bytes. A different
picture at the same index cannot silently replace it. The Journal identifies the source of each view.

The Journal groups session reports under the first recorded landing containing their commit on main.
It keeps the branch and commit in expandable details. Missing reports are identified explicitly.
A report is neither verification nor permission to land.

## Managed workers and journal

Open **Topics**, expand a topic and choose **Queue worker** on an open unassigned ticket.
An explicit queue entry authorizes one run. A coordinator can also queue an eligible ticket against a
current priority or continuation request using `tools/status.py workers queue ID --topic=NAME --request=REQUESTID`.
Withdrawing that request before dispatch holds the assignment. The service never sweeps the backlog for work.
It rechecks main, topic membership, ownership, stages, dependencies and decisions before launch.

The service checks synchronization, coordinator availability, free disk and provider availability. Its queue and
ledger stay private to the service host. Use `tools/status.py workers status` or the service for assignments and
limits. New worker sessions use the name at launch. Address messages by session ID.

**Branch activity** in Landings groups unmerged local and origin tips by their latest commit or board event.
Matching tips appear once. Quiet means at least 24 hours without activity and grants no permission to delete or land.
Expand Worktrees with tracked edits for live machine snapshots. Check for untracked files separately before cleanup.

**A machine's card** in Landings under *Machines · what is running where* lists its slots with what runs in each
(kind, branch, ticket, session, minutes, memory), then a line
for a bake and for a package, runs without a slot, and what waits for what (a slot, a gate token, a package, the job
queue), followed by the packages queued on that machine. The scripts write this list themselves
(`tools/status_run_records.py`, called by `tools/godot_slot.sh` and the runners);
a killed run leaves it at the next snapshot. `tools/status.py board` prints the same rows. A slot held from a checkout
older than the list says "started by an older script, no record".

**Kind badges.** Every running or waiting job on a machine card or in a queue starts with one badge: *Landing*, *Bake*,
*Trial bake*, *Preview*, *Gate*, *Test*, *Screenshots*, *Import*, *Tool*, *Game*, *Service* or *Other*. The kind is the run
record's or the Godot process's. A recorded job (`tools/job.sh`) has no kind of its own: its record carries its command, which
decides (`COMMAND_KINDS` in `tools/status_run_records.py`, also used for the queue's jobs). *Other* shows the command.

**Landings** shows the two landing queues side by side, with the bake queue split into *Next bake* and *Waiting*, then
the machine cards and the landed list. On a phone screen the queues stack. It reads local jobs and Godot locks on live
refresh and shows the five most recent completed slot runs.
The scheduler reserves all configured slots for exclusive imports. Python bake steps can run with all Godot slots open.
A package reports its last confirmed step from the package logs. Passing the Godot checks can leave
Python checks running. The package command allows a bake when needed and does not prove one ran.
A successful handover check alone never creates a landing request ([Landings](#landings)).
An open slot can still have a queue because of memory limits or package priority. Waits are time already
spent in line. Expand Background services for idle queue watchers and status listeners. A package and its
launcher appear as one job.
The five-hour token budget defaults to **No limit**. Reported fresh input and output still count. Cached reads are separate.
With a finite budget each new active or unmetered run reserves up to 50,000 tokens. This controls admission. A provider can report usage
only after a turn finishes, so an individual turn can exceed the reservation. Other chats affect provider
readings but do not spend this local budget.

Each fresh CLI receives the ticket, decisions and topic handover in a separate checkout. It is asked to
estimate before editing. The runner stops after 30 minutes or on a reported allowance overrun. Reports
and interrupted work stay in review. Inspect the preserved checkout before archiving a report or retrying.
The coordinator arranges review, gate and integration. Archiving leaves files intact.
**Journal** collects recent worker reports, topic progress, decisions and landings. Internal request history stays in Messages.
A board request is not an operating-system interrupt. Check the inbox between stages.

## Landings

`tools/status_landings.py` alone decides where an unlanded branch is; the terminal and the page show the same answer.

`tools/status.py landings` says whether landings are open, why, what runs, the next bake window and what a session
must send. Read it before a hand-over. The coordinator sets it:
`tools/status.py landings open|closed --why="…" --send="…"`.

**Hand over** with `tools/status.py say --request --to=coordinator "PLEASE LAND BRANCH @ SHA …"`. The push comes first.

- Only `PLEASE LAND` or `LAND PLEASE` with the branch and a commit of it counts, not a negated one ("not a PLEASE LAND",
  "I will send PLEASE LAND"). Several branches: `A @ SHA and B @ SHA`, or a list below the words with one `BRANCH @ SHA` at each item's start.
- Any other request that names a branch and a commit of it stands under *Named in a request, read it* with an excerpt.
  It does not wait to land. The coordinator reads it and resolves it.
- "has a condition, read ID" marks a hand-over with after, once, when, wait, until, hold, not yet or only if in its
  sentence or the two after it, so put a condition there.
  "later message names it, read ID" marks a waiting or planned branch that a later message to the coordinator, or by its
  owner, names without being a newer hand-over. The coordinator reads the message; planning the branch again with its
  SHA clears the second mark.
- A later `PLEASE LAND` with a newer commit replaces the earlier one. An older commit changes nothing.
- `WITHDRAW BRANCH @ SHA` takes back that commit and the older ones. A request resolved as blocked, done or superseded
  leaves Waiting; an acknowledgement does not. In the plan the branch then says "withdrawn by X" or "request blocked".
- When origin has a newer tip the board says "tip moved since". Only the named commit is handed over. After a rebase it
  says "handed-over commit rewritten, send the new SHA".
- A failed package gives its branches back to Waiting. A newer commit handed over while a package runs waits.

**Plan** (the coordinator only):

    tools/status.py plan NAME --bake --window=13:00 [--order=N] [--note=TEXT] BRANCH@SHA BRANCH@SHA
    tools/status.py plan NAME --add BRANCH@SHA    # one more branch, or a newer commit of one
    tools/status.py plan --drop NAME [BRANCH...]  # the package, or some of its branches
    tools/status.py plan --list

`plan NAME BRANCH@SHA...` replaces the package's branches; without branches it changes only the options given. A branch
without a commit is pinned to origin's tip and stands in one package only. A branch leaves the plan by itself once its commit is on main.

**One row per package** (FEAT.839). A hand-over whose commit another waiting branch already holds stands under that
branch, not on its own. The row shows the outer branch, its landing kind, its state and the hand-overs inside, each with
its own kind, owner, tickets and marks. The outer branch is, in this order:

- a planned package, by the commits it takes;
- another hand-over, by the commit it hands over;
- a joining branch on origin (`integration/…` or `prep/…`, commits in the last 48 hours) that holds at least two
  hand-overs. Until it is handed over itself its row says "being joined, not handed over".

`tools/status_packages.py` reads this from git. A commit is held when it is an ancestor, or when merging it changes no file
(a squashed or picked copy). A hand-over with a newer commit that the package lacks keeps its own row. *Landing now* lists
the packages `land_package.sh` runs, with their branches and the current step. A hand-over whose merge into main changes
nothing leaves Waiting and the plan, and is listed under *already on main*. The older commits of that branch go with it. The answers are kept per pair of commits in the
repository's Git folder (`board-contents.json`), so only new commits are compared.

**Not handed over** folds the branches with commits in the last 48 hours that are in no plan, package or hand-over, with
owner, age and commit count, and counts the older ones. Branches of the board's host that are not on origin say "not pushed". A branch whose tip is
already in a planned or handed-over commit is listed as "inside" that branch.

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
| `plan` | `tools/status.py plan`, the coordinator | a planned package: branches at their commits, order, bake or not, window, note |
| `landings` | `tools/status.py landings open` or `closed`, the coordinator | whether landings are open, why, and what to send |
| `package` | `tools/land_package.sh`, each step | the package, the step, its branches |
| `landed` | `tools/land.sh` | the commit on main and the branch |
| `message` | `say`, `ask`, `answer`, `reply`, tool notices and the page's Communication tab (as the user) | receiver, text and ID, plus a question's options or a response's parent ID |
| `ack` | `tools/status.py ack ID...`, the page's "Mark read" | the messages its session (or the user) has read |
| `answered`, `delegated`, `talk`, `verdict` | the page's For you tab, on the user's click | the ticket, the question, the user's words, the owner it is addressed to |
| `priority` | the page's P0-P3 control, on the user's click | the ticket, the asked priority, the record's priority at the click (`from`), the owner it is addressed to |
| `note` | `handoff`, `note` or a tool report | current topic handover, progress or job report |
| `hello` | a session, once: `tools/status.py hello --role=ROLE --topics=A,B` | its role and the topics it leads |

Every event carries the time, the machine, the session that ran the tool, and the branch and commit of the folder it
ran in. A tool run in a repository whose origin is not the project's writes nothing.

The snapshot is written by `tools/status.py beat`, which the session hooks call when a session starts, when a turn
starts and when a turn ends (`tools/status.py setup --hooks` adds them to the settings of the folder the sessions start in); it writes at
most once in two minutes and lists the worktrees at most once in half an hour.

## A new machine

    tools/status.py setup --hooks
    tools/status.py beat --force
    tools/status.py board

## Arch disk maintenance

On Arch, run `tools/install_status_disk.sh` from the checked checkout to install or refresh the coordinator's
user timer. It uses an isolated script copy and the installed board CLI. It needs no agent or board restart.
Check `systemctl --user list-timers indemma-disk.timer` and `journalctl --user -u indemma-disk.service`.
Pause with `systemctl --user disable --now indemma-disk.timer`. Start an extra check with
`systemctl --user start indemma-disk.service`.

Every four hours starting at midnight Arch local time, inspect storage on the Arch filesystem. Only NVIDIA GL caches and Godot Vulkan pipelines in
perf, visuals-poc, shots, ticket-shots and request-shots trials idle for seven days qualify. Skip active trials,
links and protected folders. A bake or package holding the shared lock defers cleanup. Keep captures,
databases, import caches, worktrees, source files, releases and recovery copies for separate owner review.

See **Arch disk maintenance** in Messages for free GiB after cleanup, reclaimed space and deferrals.
Post on change of health, on removal and after 24 hours of quiet. Below 60 GiB warn the coordinator.
Below 25 GiB escalate to critical. Neither threshold expands deletion scope. Failed publication retries
on the next tick. The user's XDG state directory holds `indemma-disk/removed.jsonl` and `indemma-disk/last.json`.
