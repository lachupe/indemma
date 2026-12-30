---
id: "FIX.2362"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "42364c3324", "verdict": "land", "check": ["elven_lids_map_smoke", "town_sides_smoke"], "source": "storage/topics/bugfixing-1230/review-300.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "close", "day": "2026-12-30", "source": "Bugfixing session chat, answering: May I close FIX.2361, FIX.2362, FIX.2363 and FIX.2364 without pictures?", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
---

# FIX.2362 — Planned roofs missing or short: rooms 1763 and 1776, and three town towers and stairs 3774 3775 3781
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

## Found 2026-12-30

Request: the user, 2026-12-30: "I want them ticketed". From the red tests of package wide1229b (FIX.2357). elven_lids_map_smoke: 2 of 108 rooms with a planned roof do not draw it (1763, 1776). town_sides_smoke: the lids of 3774 Eastern Tower, 3775 Eastern Stairway and 3781 Western Stairway are short by 0.70.

## Decisions and evidence

30 Dec, measured on main a4ff71d72f, rented run main-1230-084650-1136930: green: elven_lids_map_smoke, 824 checks, and town_sides_smoke, no lid off its room or walls of 552. Left: an independent review that the check still means the same and that the place is cured.

## Independent review 2026-12-30 · 42364c3324 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 42364c3324
- verdict: land
- check: elven_lids_map_smoke, town_sides_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Decisions and evidence

30 Dec: House kit (bc410bdf) built it: 42364c3324, 3ab8da32da. On main. Review 300 says close. Not closed by the tool because no landed commit carries this ticket's Fixes: line; the user's word is asked.

## Closed by the user, 2026-12-30

> close

Source: Bugfixing session chat, answering: May I close FIX.2361, FIX.2362, FIX.2363 and FIX.2364 without pictures?. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
