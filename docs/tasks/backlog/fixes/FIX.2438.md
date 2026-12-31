---
id: "FIX.2438"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "From 42132 looking east in first person the hall's vault reaches its east end; a map smoke holds every room of a hall from every eye in it, within a counted budget"}
topic_plan: "self"
fast_check: "hall_eyes_smoke"
deep_check: "ceiling_halls_smoke elven_lids_map_smoke and before/after picture of 42132"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "bc0e6703b7ba 2026-12-31"
landed_work: "2e3b7bc50798"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7fd82d8be3", "verdict": "land", "check": ["hall_eyes_smoke"], "source": "<storage>/topics/bugfixing-1230/review-330.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "bc0e6703b7ba 2026-12-31"}
stage: "live"
stage_note: "Missing to close: a review of what landed (4 commit(s) with changes after the judged 7fd82d8be3) \u00b7 planned: scenario \u00b7 From 42132 looking east in first person the hall's vault reaches its east end; a map smoke holds every room of a hall from every eye in it, within a counted budget"
---

# FIX.2438 — In first person inside, the far end of a great hall has no ceiling: a black opening high over the far wall (seen from 42132 looking east, hall h41099)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Inside, in first person, every room of a hall joined under one vault is built while the eye stands in or beside that hall, up to a counted budget of rooms.
- Rooms outside halls keep today's reach (EYES_REACH_INSIDE); seen from 42132 looking east the vault reaches the east end.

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

## Note 2026-12-30

Found 2026-12-30 beside FIX.2405; on main 0fc22a6308, not caused by that branch. Picture: storage/topics/bugfixing-1230/2405-sheet4.jpg, first row. Read in review 311 (code, data and picture, not run): inside, in first person, the window builds rooms within EYES_REACH_INSIDE = 2 cells (src/runtime/world/map_window.gd:31, 1646). 42140, the last room of hall h41099, stands 3 away: its walls are drawn, its vault, east end and skirts are not, so one looks past the edge of 42138's vault into black; 42141 and 42139 beside it are the same. FIX.150 asks that the end of what is drawn reads as tunnel or darkness, never as an opening. Rule to try: a hall joined under one vault is held whole while the eye stands in or beside it, within a counted budget of rooms (Bree and the inn load slowly already); not a wider reach for every room. Count the halls longer than two cells first.

## Independent review 2026-12-31 · 641e6d84cc · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 641e6d84cc
- verdict: land
- check: hall_eyes_smoke
- source: <storage>/topics/bugfixing-1230/review-326.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 7fd82d8be3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7fd82d8be3
- verdict: land
- check: hall_eyes_smoke
- source: <storage>/topics/bugfixing-1230/review-330.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
