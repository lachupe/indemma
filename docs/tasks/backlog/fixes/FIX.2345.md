---
id: "FIX.2345"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"test": "with learned finds waiting, a new report is in the first batch sent"}
topic_plan: "self"
fast_check: "finds_share_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-send"]
landed: "f6b1fe156ebd 2026-12-30"
landed_work: "8cd4fd510519"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "f6b1fe156ebd", "verdict": "land", "check": ["finds_share_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-2345.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "f6b1fe156ebd 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2345 — A player's own reports wait behind the game's learned notes and hit their hourly limit; the message calls the server busy
## Goal and scope

Request: the user, 2026-12-29: "Why would the server be busy? What was the limit there?" and, to "Put your reports ahead of the automatic
notes, and give them their own limit on the live server?", "Yes, please".
Outcome: the player's own reports go first and have their own hourly limit on the uploads Worker; the message says what is waiting.
Constraints: the overall 5000 records a day stay shared by all kinds; released games keep working unchanged.

## Acceptance

- With learned finds waiting in the outbox, a new report is in the first batch sent.
- After 60 learned finds in an hour a report is still accepted (200 reports an hour, 1000 a day per install).
- Finds keep their limits (60 an hour, 300 a day).
- When a limit holds something back, the message names it instead of calling the server busy.

## Validation

Game: `finds_share_smoke`. Server: `node --test` in services/requests-worker (34 of 34 at f6b1fe156e).

## Decisions and evidence

- The user approved the server's limits on 2026-12-29. Deployed that day at about 18:25 as version 897e7759-f54c-4e66-9ae1-2357391378ba; the one
  before was 9c7cd931-dd60-45f8-a887-30468c5b68f2, and going back needs no migration.
- Until the new game is released, more than 25 finds waiting at their limit can still hold a report back.
- Not measured: the first batch of a run reads every waiting file on the main thread.

## Handoff / resume

Updated: 2026-12-29 18:30 CET
Commit: fix/reports-send-1229 @ f6b1fe156ebd0061974813f745d00523b028ef5d
Implemented: game and server
Validation: reviewed LAND (game) and DEPLOY (server)
Next action: land the game's part
Blockers / unverified: none

## Independent review 2026-12-29 · f6b1fe156ebd · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: f6b1fe156ebd
- verdict: land
- check: finds_share_smoke
- remaining: none
- source: storage/tmp/hardening/review-2345.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
