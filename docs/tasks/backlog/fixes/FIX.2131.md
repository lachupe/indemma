---
id: "FIX.2131"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The action bar shows the verbs of the shop one stands in after walking shop to shop"}
topic_plan: "self"
fast_check: "inventory_actions_smoke"
deep_check: "quick gate landing"
review: {"reviewer": "Opus reviewer a724ad09cffbd17aa (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "cc520f8ed963", "verdict": "land", "check": ["inventory_actions_smoke"], "source": "storage/bugfixing-ten-1227/review-three.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-nobake-1228@782faabb88"
worktree: "bugfix-lead-1227"
stage_note: "ready for the coordinator, no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-nobake-1228@782faabb88", "started": "2026-12-28T04:05:31Z"}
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
