---
id: "FIX.2121"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Live session bugs"
review: {"reviewer": "fight-refusal-review", "model": "Opus 5.6", "day": "2026-12-27", "sha": "762cf4b330e9", "verdict": "land", "check": ["auto_gate_smoke", "character_sheet_smoke", "quiet_read_smoke"], "source": "<storage>/readings/fight-refusal-1227/review.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
verification: {"test": "auto_gate_smoke, character_sheet_smoke and quiet_read_smoke pass: a read refused or stopped by a fight waits and goes later, with no Log line and no failure on the sheet"}
topic_plan: "self"
fast_check: "quiet_read_smoke"
deep_check: "auto_gate_smoke, character_sheet_smoke"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
stage: "handed-over"
branch: "fix/package-smokes-1227@cc0ffcd5b9"
worktree: "mume3d"
stage_note: "In the joint branch fix/package-smokes-1227 @ cc0ffcd5b9; the coordinator merges it into the package, whose gate covers it"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Live session bugs", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/package-smokes-1227@cc0ffcd5b9", "started": "2026-12-27T22:14:52Z"}
---

# FIX.2121 — A read refused because of a fight waits and goes later, and never stops the open sheet
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A quiet read that MUME refuses because of a fight, or that a fight stops, waits and is asked again later.
- The open character sheet does not count it as a failed read and does not stop asking.
- The Log gets no line about it.

## Validation

auto_gate_smoke, character_sheet_smoke, quiet_read_smoke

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

## Request and cause

Found by the coordinator's review of fix/client-reads-joint-1227 on 2026-12-27. Quiet v3 of the shared core refuses automatic reads with 'fight'; the client only retried 'not idle'. A login stat or prac could be lost for the session, and two refusals paused the open sheet. Done when such a read waits for its quiet moment and goes once, and the open sheet keeps asking. Checks: auto_gate_smoke, character_sheet_smoke.

## Independent review 2026-12-27 · 762cf4b330e9 · fight-refusal-review

- reviewer: fight-refusal-review
- model: Opus 5.6
- day: 2026-12-27
- sha: 762cf4b330e9
- verdict: land
- check: auto_gate_smoke, character_sheet_smoke, quiet_read_smoke
- source: <storage>/readings/fight-refusal-1227/review.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
