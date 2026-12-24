---
id: "FIX.1651"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"test": "the smoke passes"}
worker_size: "small"
topic_plan: "self"
fast_check: "character_sheet_smoke"
deep_check: "a picture at 1280x800"
review: {"reviewer": "fresh reviewer FIX.1651", "day": "2026-12-24", "sha": "6a0df605d72b", "verdict": "land", "check": ["character_sheet_smoke"], "source": "storage/topics/bugfixing-1223/review-1651.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1651"]
stage: "handed-over"
branch: "fix/1651-character-sheet-one-page-1224@7edfd162aa366900170ad15b63928fb3a2713035"
worktree: "mume3d-bf-1651"
stage_note: "Test only. Reviewed at 6a0df605d7; since then only main 719a9e54b3 merged in. Rented landing gate PASSED on this tip. handover_check asks only for a local import, not run because arch takes none of ours."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1651", "branch": "fix/1651-character-sheet-one-page-1224@7edfd162aa366900170ad15b63928fb3a2713035", "started": "2026-12-24T17:56:01Z"}
---

# FIX.1651 — character_sheet_smoke fails on main: the full character sheet does not fit one page at 1280x800
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The full character sheet fits one page at 1280x800 again, with no text lost or made unreadable.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- character_sheet_smoke is green, its check unchanged.
- It is known which change made the sheet longer.

## Validation

character_sheet_smoke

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

## Validation

character_sheet_smoke. Seen 2026-12-24 on origin/main 8cbc59f499, rented machine: 'at 1280x800 with full data the character sheet fits on one page without vertical scrolling', 109 checks ran, 1 failed.

## Independent review 2026-12-24 · 6a0df605d72b · fresh reviewer FIX.1651

- reviewer: fresh reviewer FIX.1651
- day: 2026-12-24
- sha: 6a0df605d72b
- verdict: land
- check: character_sheet_smoke
- source: <storage>/topics/bugfixing-1223/review-1651.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Cause 2026-12-24

The sheet did not get longer. The loading strip (FIX.1515, 30fd9e4a1a) stays four seconds after loading and holds windows 54 px lower; the smoke measured in that time (558 px of content in 529). The smoke now lets the strip go first; its check is unchanged. In the game the window grows back when the strip goes (by reading: loading_panel.gd queue_layout, hud.gd place_all, window_place.gd fill), except a window the player sized by hand.

## Independent review 2026-12-24 · 6a0df605d72b · fresh reviewer FIX.1651

- reviewer: fresh reviewer FIX.1651
- day: 2026-12-24
- sha: 6a0df605d72b
- verdict: land
- check: character_sheet_smoke
- source: storage/topics/bugfixing-1223/review-1651.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
