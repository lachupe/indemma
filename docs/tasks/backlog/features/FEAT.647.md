---
id: "FEAT.647"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "8bb0aaf7d347 2026-12-17"
implementers: ["mume-e3 (b8c7cd3d-0cb1-5d05-b372-bd0ffed6b200)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "ea2439f486", "verdict": "land", "check": ["test_status_page.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "8bb0aaf7d347 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FEAT.647 — Board job lines say what runs, for which ticket, by whom and how long
## Goal and scope

Request: the user, 2026-12-16, about the line "land-decided1216: tools/land.sh --sha=bce594a... --name=decided1216 --session=coordinator --gate --after-package=200 [Run log] landing · Coordinator 3aef3fc29180": "I do not understand about a single thing. ... What I want to know is: What is landing doing: baking, testing, building, taking screenshots. Which session or worker does it. For which topic, which ticket, which prio and short, lets say 45 chars description of the ticket. And then also how long it takes and possibly how long it will take. Possibly i should be able to find out more about this jobs in: Sesssion, Workers or ticket itself. The test here should contain links to them. There is might want the information about branches, commit hashes etc". Also: "Go over all board and check how you print data about sessions, MR's, commits and tickets."
Outcome: every row in Landings and queue (waiting, in progress, job queue, landed) leads with what the job does (Baking with its bake step, Testing, Building, Taking screenshots, Preparing, Waiting for a named package or queue, Landed), then its tickets (id linked to a new /ticket/ID page, priority, track, title cut to 45 characters), then who runs it (coordinator run log, session transcript or Sessions card), running or waiting time and an estimate from the typical duration of past landings and packages (with or without a bake). Branch, commit, job name, command and last log line sit in a collapsed details line. Ticket ids in messages, session cards, branches, topics and worker jobs link to /ticket/ID, which shows the record, its stage, priority, branch, landing and board history.
Depends on: none
Constraints: ADR 0366, 0368, 0399 (the board is the view of journal, landings and statistics)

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

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-16. Judged SHA: 8bb0aaf7d3. That is the landed commit. Verdict: LAND, after a HOLD at 40b205c1d6. Original: <storage>/reviews/feat-647-review.md.

## Independent review 2026-12-22 · ea2439f486 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: ea2439f486
- verdict: land
- check: test_status_page.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
