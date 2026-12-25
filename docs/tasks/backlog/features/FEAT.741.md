---
id: "FEAT.741"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Every machine's card lists its slots with what runs in each and what waits"}
topic_plan: "self"
fast_check: "tests/test_status_board.py"
deep_check: "tests/test_status_board.py, test_status_page.py, test_godot_slot.py, test_status_store.py"
landed: "7d5f770d5944 2026-12-24"
review: {"reviewer": "claude-reviewer-741b", "model": "claude-opus-5-5", "day": "2026-12-23", "sha": "abf6bdeecae9", "verdict": "land", "check": ["test_status_run_records.py", "test_godot_slot.py"], "remaining": "the rented machine's storage/rented/remote.sh writes no run records; the ssh-reported card is not yet shown live", "source": "<storage>/review-741-1223/findings.md", "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "landed": "7d5f770d5944 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.741 — Status board: each machine's script reports its slots and what runs in them right now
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

## Request and design 2026-12-23

Request, the user 2026-12-23: "Status tool does not show properly, what exactly runs on which machine. We need a redesign of tracking and display, i guess." On the proposal "Each test, gate, screenshot, bake or package writes one record when it's requested, started and finished: machine, kind, branch, ticket, session, and what it's waiting for. The shared tools write it, so sessions don't have to remember. The page then shows one block per machine": "This should be part of the script on each machine. Script reports to status board. We have slots per machine, each machine shows what is running right now" Outcome: a card per machine whose body is that machine's slots: one line per slot (kind, branch, ticket, session where known, minutes, memory), free slots as free, below them what waits and for what. A bake and a package take a line of their own. No raw command lines. Design, from those words: 1. The script that gives out the slots on each machine (tools/godot_slot.sh, with the runners that start it: tests/run_all.sh, tools/quick_gate.sh, tools/batch_captures.sh, bake/release.sh, tools/land_package.sh, tools/job.sh) keeps the machine's own list of runs: a small record at request, at start, at the end, removed or marked dead when its process is gone. Sessions do nothing. Records are local files: no network inside the slot path, and a failed record never fails or delays a run. 2. The machine reports that list in its snapshot (tools/status.py beat, complete_snapshot). A machine without the board's repository (the rented one: no GitHub key there) is asked over ssh by the test machine and published from there, as storage/rented/board.sh does now; its own admission script storage/rented/remote.sh writes the same records. 3. Board and page show the reported list. The guessing from process lists and job commands (godots_here, holders, raw job commands) goes once the records carry the same. Seen 2026-12-23: arch jobs print as "bash -c tools/quick_gate.sh\ --landing\;\ g=\$\?..." without a branch; gates waiting for a gate token are listed as running; the rented machine's running tests, screenshots, bake and queue are not shown although its snapshot holds its Godots. Acceptance: - With known runs on arch, the board lists each once, with kind and branch, in its slot; a waiting gate shows as waiting and for what. - A run killed with SIGKILL disappears from the list by the next snapshot. - A machine reported over ssh shows the same card as arch. - No line of the card is a raw shell command. - godot_slot.sh gives out slots as before: its tests are green.

## Independent review 2026-12-23 · abf6bdeecae9 · claude-reviewer-741b

- reviewer: claude-reviewer-741b
- model: claude-opus-5-5
- day: 2026-12-23
- sha: abf6bdeecae9
- verdict: land
- check: test_status_run_records.py, test_godot_slot.py
- remaining: the rented machine's storage/rented/remote.sh writes no run records; the ssh-reported card is not yet shown live
- source: <storage>/review-741-1223/findings.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
