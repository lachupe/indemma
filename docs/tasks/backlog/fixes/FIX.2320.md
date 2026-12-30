---
id: "FIX.2320"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "the acceptance points hold in a test that is red before the cure"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "9a363c3ad90e 2026-12-30"
landed_work: "9f91290b0a37"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "7f6fee6dc7df", "verdict": "land", "check": ["connected_profile_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-173.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "9a363c3ad90e 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2320 — First real room after login stays Undiscovered until a typed look
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The first real room after login shows as discovered without a typed look.
- The start room shown before login is not learned as a room of the character.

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

## Live test 2026-12-29

Found in laptop live test 2026-12-29 (board ba18de5198b0 + correction 03cfb95585d3), USER REPORT: "he did not automatically learn the very first room". Login 13:47:37, room 117080 learned only at 13:47:59 after a typed look. Also pre-login start room 1 shows "Undiscovered" via MapExplorer.update_room_details() (map_explorer.gd:601-616) while game_away is empty. Live testing code read (likely, not proven): DiscoveryController.note_live_visit() empties _room_info_pending before discovery_character_matches(); a position arriving before the start profile is replaced by the character profile (check_observed deferred) uses up MUME Room.Info and apply_profile() does not count the room again. Check: start on another profile, log in without look -> first room must be learned.

## Independent review 2026-12-30 · 7f6fee6dc7df · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 7f6fee6dc7df
- verdict: land
- check: connected_profile_smoke
- source: storage/topics/bugfixing-1224b/review-independent-173.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
