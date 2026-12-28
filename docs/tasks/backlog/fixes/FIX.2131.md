---
id: "FIX.2131"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The action bar shows the verbs of the shop one stands in after walking shop to shop"}
topic_plan: "self"
fast_check: "inventory_actions_smoke"
deep_check: "quick gate landing"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "aaa5721e40fa 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer a724ad09cffbd17aa (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "cc520f8ed963", "verdict": "land", "check": ["inventory_actions_smoke"], "source": "storage/bugfixing-ten-1227/review-three.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "aaa5721e40fa 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2131 — Walking from one shop straight into another keeps the first keeper's Mend and Resize buttons in the inventory
## Goal and scope

Request: found by the independent review of FIX.1951, 2100 and 2111 on 2026-12-28 (storage/bugfixing-ten-1227/review.md on the laptop); the user the same day: "File and fix. Write the tickets, then fix all three here, with review and tests"
Outcome: the inventory's action bar follows the keeper: walked from one shop straight into another, it shows the verbs of the shop one stands in.
Cause: the window rebuilds the bar only when "in a shop" turns on or off; between two shops it stays on.

## Acceptance

- A dented sword selected at a weaponsmith shows Mend; walked straight into a general shop, Mend is gone and Offer and Sell stay; at an armourer a carried shield shows Resize, and at the weaponsmith it does not.

## Validation

inventory_actions_smoke (check_next_shop)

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

## Independent review 2026-12-28 · cc520f8ed963 · Opus reviewer a724ad09cffbd17aa (independent, read only)

- reviewer: Opus reviewer a724ad09cffbd17aa (independent, read only)
- model: opus
- day: 2026-12-28
- sha: cc520f8ed963
- verdict: land
- check: inventory_actions_smoke
- source: storage/bugfixing-ten-1227/review-three.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
