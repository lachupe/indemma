---
id: "FIX.1529"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "From 117097 or 117063 the miniature of Bree draws both houses 117718 and 119723"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "No code test named; picture check"
deep_check: "Picture of the miniature after bake nb1233"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/city-miniatures-1224"
worktree: "mume3d-bree-line-1223"
stage_note: "Assigned to House kit on the user's word (2026-12-24); in work"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-bree-line-1223", "branch": "feat/city-miniatures-1224", "started": "2026-12-24T21:54:39Z"}
track: "House kit track"
---

# FIX.1529 — Small Bree draws no house for the taphouse and Mantra's chamber (117718, 119723)
## Goal and scope

Request: Title of the ticket: small Bree draws no house for the taphouse and Mantra's chamber (117718, 119723).
Outcome: The miniature of Bree (the small city) shows a house for the taphouse 117718 and Mantra's chamber 119723. The full-size houses are whole already.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen after the bake nb1233 from 117097 or 117063, the miniature of Bree draws both houses (117718 and 119723).

## Validation

One picture of the miniature from 117097 or 117063 after nb1233; tests: not named, not decided. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Mostly cured already: the full-size houses are whole (closing review 2026-12-24); only the picture of the miniature after nb1233 is missing.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closing review 2026-12-24

Kept open. The full-size houses are whole. The ticket is about the miniature of Bree: missing is one picture of it after nb1233 from 117097 or 117063 with both houses. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 117718, 119723, 117097, 117063

## Closing review 2026-12-25

Held. The code is on main (small_town.gd, small_town_smoke). Missing: the Bree bullet; the pictures are far landscape and Bree is a label with no readable houses. Cheapest proof: a close high orbit centred on 117718, then 119723.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: not met. Bree's miniature is the prebuilt bree.glb; tools/house_lab/bree_small.py cuts a window out of the town and leaves 13 of 48 houses out, 117718 and 119723 among them (119723 stands on top of 119367, one house for the two would do). Either widen the window to the north slope or record that the cut is meant (see MAPEDIT.1533 about the north side).
