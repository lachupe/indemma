---
id: "FEAT.771"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.771 — Status board: a topic's page draws a timeline of its tickets, step by step, from the records and events
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and design, 24 December 2026

# Topic page: a timeline drawn from the tickets (design, 24 December 2026) The user: "Can you draw me a sort of small gant diagram with all your tracks and show where you are on each? Can we actually have this for every topic?? Somehow?? If you'll manage - design this for the status boards topic page. How to change tools, orga and planning process, so that the diagram would be drawn easilly just from the tickets data - features, fix and mapedits etc" ## What the user sees On a topic's page, above the ticket groups, one chart. One row per open ticket, in the order of the next landing. Left: plain title, id small. Right: bars on a time axis (last 3 days, today, next 2 days; a switch for 2 weeks). - Solid bar per step, one colour each: Plan, Build, Look (tests and pictures), Review, Gate, Bake and landing, Check in the game. - Hatched bar: waiting, with the reason in words: you, a bake, the machine, another ticket, landing. - Pale bar right of the "now" line: forecast. Never drawn for a ticket that waits on the user. - A mark at each landing and bake; tickets that go into the same bake stand together under its name. - Closed tickets of the last 3 days folded into one line "landed", with a count. - The same rows as text: `tools/status.py timeline --topic=NAME`, for a chat. ## What exists already (event counts of the store on 24 December) stage 2,923 (with pickup time, branch, session), gate 3,012 (branch, seconds, result), handover 1,886, package 4,738, landed 740, status 1,027, ticket 1,085. The topic page already has a calendar (tools/status_topic.py, calendar()), but it draws one bar from the first to the last record and no steps. ## How each step is read, with no new typing | Step | Starts | Ends | |---|---|---| | Plan | ticket created | first pickup | | Build | pickup (stage in-progress) | first run, review or hand-over after it | | Look | first test or picture run on the ticket's branch | last run before review or hand-over | | Review | review asked | verdict; HOLD goes back to Build | | Gate | first gate event on the branch | passed gate | | Bake and landing | hand-over | landed event | | Check | landed | status done | A ticket may go round Build, Look, Review several times: every round is drawn. ## What is missing, smallest first 1. **Every job has a ticket and its own branch.** One ticket may hold no more than one branch in work. Jobs a session runs under a big ticket get a child ticket (`parent`). Today several House kit jobs run without: they could not be drawn. 2. **Pick-up at the start of a worker,** by the tool that starts it, with title, topic (`track`, ADR 0549) and `needs_bake`. `context_pack.py` and the worker brief print the line; a branch pushed without a picked-up ticket is named on the board. 3. **Runs on the rented machine write events** (FEAT.741's open rest: remote.sh writes no run record): queued, started, ended, branch, kind, exit. 4. **Reviews write an event** at the request and at the verdict (ticket_review.py; today the verdict stands only in the record). 5. **Waiting has a reason** derived in this order: open question to the user; a dependency not done; a run in the queue; handed over with `needs_bake`; handed over without. Only when none fits may a session state one. 6. **Forecast:** the median time of that step over the last 14 days for the same kind (fix, feature, map edit), and the next planned bake. No hours typed by hand. All new fields are optional, so older checkouts keep reading the records. ## Planning process - The topic's lead orders tickets with `depends` and the planned package (`status.py plan`), nothing else; the chart follows. - A brief to the user takes its table from the same command, so page and chat cannot differ. - The chart must never need a session to repaint it. If it is wrong, an event is missing, and that is a fix ticket. ## Steps to build A. Read-only prototype over today's events: rows, steps, waits; page section and text command. Shows how much can be drawn now. B. Rented runs and reviews write events; pick-up line in the briefs; check for branches without a ticket. C. Forecast and bake groups; the old calendar goes.
