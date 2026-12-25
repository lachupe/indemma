---
id: "FEAT.742"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "The page holds the listed views and no provider, account, limit or token usage reading"}
topic_plan: "self"
fast_check: "tests/test_status_page.py"
deep_check: "tests/test_status_page.py, test_status_board.py, test_status_accept.py, test_status_topic.py"
implementers: ["c330392c-783d-5c80-969b-fa34620089c6"]
landed: "47319cc89990 2026-12-24"
landed_work: "47319cc89990"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.742 — Status board: only machines, queues, landings, tracks, tickets, decisions and sessions; provider and limit info goes
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No provider, account or session-limit reading on the page; the Token usage page stays, with the board's header and a working Back.
- Overview: machines, then ticket states (fix, perf, map edit, bake), then the topics being worked on, then session counts.
- Landings: tickets, the normal and the bake queue side by side (next bake, waiting), the machines with what runs where, then what landed.
- For you holds only what needs the user; a message is written in a popup; priorities are set on the Topics tab only.

## Validation

Test-only proof (Python page and tools, no Godot): test_status_page.py, test_status_board.py, test_status_accept.py, test_status_topic.py,
test_status_landings.py, test_status_providers.py, test_status_workers.py, test_landing_kind.py, test_layout_editor_server.py.
The page was also looked at in a browser, desktop and phone width (storage/status-page-742/).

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

## Request and scope 2026-12-23

The user, 2026-12-23: "Proposals as well remove codex etc CLI and session limits info from the status board. I think i'll install orca or similar multiplexer for sessions, this info will go this way. Lets keep hardware overview, queues overview landings overview topics/tracks and tickets overview ticket types dashboard Acceptance / decisions tool possibly layout editor? when needed? Sessions, workers - as overview shows it" Depends on FEAT.741 (each machine's script reports its slots): start from its branch once it is reviewed; both change tools/status_page.py. Stays or comes: 1 machines (hardware, slots and what runs in them: FEAT.741); 2 queues (landing queue, gates, tests, bakes, per machine); 3 landings; 4 tracks and topics with their tickets; 5 tickets by type (map edits, fixes, features, perf, bake) with counts by state; 6 acceptance and decisions, proposals to the user included (read from "Proposals as well"; the user can correct this); 7 sessions and workers as the overview shows them now; 8 a link that starts the layout editor (tools/layout_editor/server.py) when it is wanted, nothing of it on the page itself. Goes from the board and the page: CLI presence and accounts, five-hour and weekly limits, the Token usage and Agent efficiency pages, the readings in the machine snapshot (capacity) and tools/status_capacity.py with its test and manual section once nothing reads them. FEAT.697 (token usage on the board) is superseded by this if its view goes. Not decided: tools/status_providers.py, status_workers.py and status_dispatch.py also START workers and the coordinator (limits choose the provider there; context packs name the command). Only their display goes here. Whether the starting goes too is asked when the user has chosen the multiplexer.

## Priorities and what is worked on 2026-12-23

The user, 2026-12-23: "Allow me to edit priorities, but this functionality belongs to the topics tab I guess i need overview WHAT is being worked on, not which sessions work on what, right." So: the overview's main list is the WORK, grouped by track and topic: each ticket in work once, with its title, its state (being coded, testing, waiting for a gate, waiting to land, baking, waits on the user) and since when. The state comes from the runs, queues and landings (FEAT.741's records), not from what a session says. A session or worker is a small detail on the ticket's line, never the heading. This replaces "sessions and workers as the overview shows them now" as the ordering; sessions with no ticket stay as one short line at the end. Priorities are edited in the topics tab only: the P0 P1 P2 P3 buttons go from the other views, which show the priority as plain text.

## The second list 2026-12-23

The user gave a layout list to session "Orga Small" after the request above, then chose this ticket's branch: "Implement the things i gave orga
session as well". Words: storage/status-page-742/users-words-orga.md. Where they differ the later list holds, so the Token usage page stays
(provider and session limits stay gone). Queue layout: "Keep bake queue separate from the normal queue. normal and bake queues next to each
other. Bake split in two parts - waiting and next bake. Then machines with what is running where. And then landed list." Then: "On the overview
page, pull the tickets states above". Open: what "Proposals as well" asks for (asked 2026-12-23); "needs my input" among blockers is a text rule.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
