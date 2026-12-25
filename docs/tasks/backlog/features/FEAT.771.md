---
id: "FEAT.771"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "claude-reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-24", "sha": "9b6fb9c06e", "verdict": "land", "check": ["test_timeline_writers.py", "test_status_timeline.py", "test_status_topic.py"], "remaining": "F5: extra() still runs one git log per open ticket branch on a cache miss (now at most once per 5 minutes); not measured", "source": "review of f3c1c87f21..9b6fb9c06e, 85 tests pass", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.771 — Status board: a topic's page draws a timeline of its tickets, step by step, from the records and events
## Goal and scope

Request: "Can you draw me a sort of small gant diagram with all your tracks and show where you are on each? Can we actually have this for every topic??" (the user, 24 December 2026; design below).
Outcome: the topic page and `tools/status.py timeline --topic=NAME` draw one row per open ticket with its steps (Plan, Build, Look, Review, Gate, Bake and landing, Check), waits with their reason, quiet days and landings, from records, board events and git. Step A reads existing data; step B adds the writers (status, hold, review, landed, run events) and branch matching. Step C (forecast, bake groups, retiring the old calendar) is not part of this landing.
Depends on: none.
Constraints: events go through `status_store.emit`, which never raises; old events and records still read; no test writes the real board store.

Fact and owner: the topic's ticket list is decided in `status_board.with_assigned` (assigned track only; a ticket a session merely created does not join it); the timeline rows in `tools/status_timeline.py`.

## Acceptance

- A topic page and the text command show one row per open ticket with steps, waits and the red now line; no past bar crosses the now line (test_no_past_bar_crosses_the_now_line).
- Status, hold, review, landed and run events are written by the tools that do the work and drawn; the count of gated branches no ticket claims is shown.
- A topic holds open tickets assigned to its track (record track, pick-up, owner), not tickets a session only created.
- Old events and records still read; no test writes the real store.

## Validation

tests/test_status_timeline.py, tests/test_status_topic.py, tests/test_timeline_writers.py, tests/test_status_run_records.py, the other test_status*.py, test_task_index.py, test_records.py, test_verify_tickets.py (609 tests green on the merge of origin/main). Gate: rented.sh gate --landing. Pictures of House kit (light, dark) from step B stand in the review folder; not redrawn after the last changes (no headless browser on this machine).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 24 December 2026 UTC
Commit: 9b6fb9c06e
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: steps A and B, membership by assignment only, now-line clamp.
Validation: 609 status, task and record tests green at 9b6fb9c06e; gate and review pending.
Next action: land after the gate and the review verdict.
Blockers / unverified: pictures not redrawn; README numbers of other topics not re-measured.

## Request and design, 24 December 2026

# Topic page: a timeline drawn from the tickets (design, 24 December 2026) The user: "Can you draw me a sort of small gant diagram with all your tracks and show where you are on each? Can we actually have this for every topic?? Somehow?? If you'll manage - design this for the status boards topic page. How to change tools, orga and planning process, so that the diagram would be drawn easilly just from the tickets data - features, fix and mapedits etc" ## What the user sees On a topic's page, above the ticket groups, one chart. One row per open ticket, in the order of the next landing. Left: plain title, id small. Right: bars on a time axis (last 3 days, today, next 2 days; a switch for 2 weeks). - Solid bar per step, one colour each: Plan, Build, Look (tests and pictures), Review, Gate, Bake and landing, Check in the game. - Hatched bar: waiting, with the reason in words: you, a bake, the machine, another ticket, landing. - Pale bar right of the "now" line: forecast. Never drawn for a ticket that waits on the user. - A mark at each landing and bake; tickets that go into the same bake stand together under its name. - Closed tickets of the last 3 days folded into one line "landed", with a count. - The same rows as text: `tools/status.py timeline --topic=NAME`, for a chat. ## What exists already (event counts of the store on 24 December) stage 2,923 (with pickup time, branch, session), gate 3,012 (branch, seconds, result), handover 1,886, package 4,738, landed 740, status 1,027, ticket 1,085. The topic page already has a calendar (tools/status_topic.py, calendar()), but it draws one bar from the first to the last record and no steps. ## How each step is read, with no new typing | Step | Starts | Ends | |---|---|---| | Plan | ticket created | first pickup | | Build | pickup (stage in-progress) | first run, review or hand-over after it | | Look | first test or picture run on the ticket's branch | last run before review or hand-over | | Review | review asked | verdict; HOLD goes back to Build | | Gate | first gate event on the branch | passed gate | | Bake and landing | hand-over | landed event | | Check | landed | status done | A ticket may go round Build, Look, Review several times: every round is drawn. ## What is missing, smallest first 1. **Every job has a ticket and its own branch.** One ticket may hold no more than one branch in work. Jobs a session runs under a big ticket get a child ticket (`parent`). Today several House kit jobs run without: they could not be drawn. 2. **Pick-up at the start of a worker,** by the tool that starts it, with title, topic (`track`, ADR 0549) and `needs_bake`. `context_pack.py` and the worker brief print the line; a branch pushed without a picked-up ticket is named on the board. 3. **Runs on the rented machine write events** (FEAT.741's open rest: remote.sh writes no run record): queued, started, ended, branch, kind, exit. 4. **Reviews write an event** at the request and at the verdict (ticket_review.py; today the verdict stands only in the record). 5. **Waiting has a reason** derived in this order: open question to the user; a dependency not done; a run in the queue; handed over with `needs_bake`; handed over without. Only when none fits may a session state one. 6. **Forecast:** the median time of that step over the last 14 days for the same kind (fix, feature, map edit), and the next planned bake. No hours typed by hand. All new fields are optional, so older checkouts keep reading the records. ## Planning process - The topic's lead orders tickets with `depends` and the planned package (`status.py plan`), nothing else; the chart follows. - A brief to the user takes its table from the same command, so page and chat cannot differ. - The chart must never need a session to repaint it. If it is wrong, an event is missing, and that is a fix ticket. ## Steps to build A. Read-only prototype over today's events: rows, steps, waits; page section and text command. Shows how much can be drawn now. B. Rented runs and reviews write events; pick-up line in the briefs; check for branches without a ticket. C. Forecast and bake groups; the old calendar goes.

## Independent review 2026-12-24 · 9b6fb9c06e · claude-reviewer

- reviewer: claude-reviewer
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: 9b6fb9c06e
- verdict: land
- check: test_timeline_writers.py, test_status_timeline.py, test_status_topic.py
- remaining: F5: extra() still runs one git log per open ticket branch on a cache miss (now at most once per 5 minutes); not measured
- source: review of f3c1c87f21..9b6fb9c06e, 85 tests pass
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Landed, 2026-12-24

On main as 7202cb304f, live on the board. The remaining point F5 is measured: the whole page builds in 18.4 s against 15.2 s before, on the real store; accepted. Later: a run's end and exit, the start of a dependency wait.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
