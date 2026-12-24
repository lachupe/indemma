---
id: "FIX.1627"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "117660 shows four wide windows"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at 117660 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:59Z"}
---

# FIX.1627 — Dainty Home 117660 tells of four wide windows, the house kit draws two gable windows
## Goal and scope

Request: Found 2026-12-24 by Graphics (FEAT.749 study): 117660's words say "curtains on four wide windows"; its crown in data/house_kit/bree_crowns.json holds two gable windows.
Outcome: Dainty Home 117660 shows the four wide windows its words tell of. Not checked yet whether the ground-floor wall bays (side_kit_draw.gd glazed_field()) draw windows there.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen from outside after the bake, 117660 shows four wide windows (bays and gable together), or the ticket records why two.

## Validation

A look at 117660 after the bake; tests: not named, not decided.

Capture rooms: 117660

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

## Found 2026-12-24

Told by Graphics (FEAT.749 study). 117660's words: "curtains on four wide windows". Its crown in data/house_kit/bree_crowns.json holds two gable windows. Not checked yet: whether the ground-floor wall bays (side_kit_draw.gd glazed_field()) draw windows there; look after the bake. House kit's.
