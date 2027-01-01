---
id: "PERF.323"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
review: {"reviewer": "Claude subagent (Opus), fresh context", "model": "Claude Opus", "day": "2027-01-01", "sha": "2be457dc7f34", "verdict": "land", "check": ["found_land_smoke"], "measured": "making the list 1.6 ms a frame before, 0 after", "remaining": "none", "source": "storage/topics/hidden-list-0101/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
verification: {"measurement": "land in a settled view stays under 0.5 ms a frame"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "found_land_smoke"
deep_check: "the land line of a settled view in a frames log"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "handed-over"
branch: "perf/245-sound-steps-0101@fe615dd22c6b115bc968fc4c85633941645e8d40"
worktree: "mume3d-under-body"
stage_note: "Lands with PERF.245 on this branch. Landing gate on fe615dd22c6b115bc968fc4c85633941645e8d40: only old_kit_smoke (room 101801, on main, MAPEDIT.1857) and test_project_audit (ADR 0620's wording in the ledger, since mended, 27 of 27 pass in a rerun) were red."
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/245-sound-steps-0101@fe615dd22c6b115bc968fc4c85633941645e8d40", "started": "2027-01-01T22:22:13Z"}
---

# PERF.323 — The list of hidden ways is built anew every frame
## Goal and scope

Request: found by Performance tickets on 2027-01-01 while measuring a view in which nothing moves.
Outcome: the list of hidden ways is made once for a map, not in every frame. How a found way changes the land stays as it is.
Depends on: none
Constraints: a way found, forgotten, or Discovery switched on or off still changes the land at once; the baked map's seats file stays the only source.

Fact and owner: none new; the hidden ways are read by BuriedWays from the baked mouth seats.

## Acceptance

- In a frame in which nothing changed the list is not made again.
- Another map has its own list.
- A found way is still laid into the land and a forgotten one taken out.

## Validation

found_land_smoke

## Decisions and evidence

- Making the list takes 1.53 to 1.68 ms (storage/topics/arrival-minute-0101/now-3.log). Land in a settled view: 1.91 to 2.57 ms a frame before at the start room (now-1.log), 0.11 to 0.14 ms after at 1607. The two places differ, so only the 1.6 ms of the list are proven directly.
- Independent review: LAND (storage/topics/hidden-list-0101/REVIEW.md).

## Handoff / resume

Updated: 2027-01-01, CET
Commit: 2be457dc7f, merged into perf/245-sound-steps-0101
Implemented: FoundLand keeps the list until the map is another one.
Validation: reviewed; the landing gate on the joined branch is still to run.
Next action: landing gate once the running landing is on main, then hand over.
Blockers / unverified: none

## Note 2027-01-01

The list costs 1.53 to 1.68 ms each time it is made, and it was made in every frame. Kept now until the map or its land is another one: branch perf/323-hidden-list-0101 @ 1da78e3d20. Land in a settled view: 1.98 to 2.57 ms a frame before (the start room), 0.11 to 0.14 ms after (1607), headless on arch. found_land_smoke 57 checks green with the new check; no bake step wakes. Logs: storage/topics/arrival-minute-0101/now-1.log and now-3.log. Left: review, landing gate, hand over together with PERF.245.

## Independent review 2027-01-01 · 2be457dc7f34 · Claude subagent (Opus), fresh context

- reviewer: Claude subagent (Opus), fresh context
- model: Claude Opus
- day: 2027-01-01
- sha: 2be457dc7f34
- verdict: land
- check: found_land_smoke
- measured: making the list 1.6 ms a frame before, 0 after
- remaining: none
- source: storage/topics/hidden-list-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb
