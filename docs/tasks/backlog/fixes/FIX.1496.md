---
id: "FIX.1496"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "No Rivendell roof stands through the room above in 8048, 1709 and the rooms listed"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Pictures inside 8048 looking east and 1709 looking west"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:32Z"}
---

# FIX.1496 — Roofs in Rivendell stand up through the rooms above them (8015 and 8056 to 8057, 103176, 105212; 114395, 114396; 1638)
## Goal and scope

Request: Title of the ticket; closing review 2026-12-24.
Outcome: Roofs in Rivendell do not stand up through the rooms above them: 8015, 8056, 8057, 103176, 105212, 114395, 114396, 1638.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 8015, 8056, 8057, 103176 and 105212 no roof pokes through (proved after nb1233).
- A picture from inside 8048 looking east and one from inside 1709 looking west show no roof through the room above.
- 114395, 114396 and 1638: not shown as proved in the notes; look at them.

## Validation

Pictures only (after the bake nb1233): inside 8048 looking east, inside 1709 looking west; tests: not named, not decided. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md.

Capture rooms: 8048, 1709

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Mostly cured already: proved after nb1233 for 8015, 8056, 8057, 103176, 105212; only the two pictures (8048 east, 1709 west) are missing.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closing review 2026-12-24

Kept open. Proved after nb1233: 8015, 8056, 8057, 103176, 105212. Missing: one picture inside 8048 looking east and one inside 1709 looking west. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md

## Closing review 2026-12-25

Held. 8048 east and 1709 west show no roof through the ceiling. Missing: bullet 3 (114395, 114396, 1638) was never looked at. Cheapest proof: an orbit from above and an eyes-inside view of those three rooms. Test tests/test_roofs_through_floors.py names no room of this ticket, so it does not close it.
