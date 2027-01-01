---
id: "PERF.245"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "Reduce scan CPU with identical sound output. Record update frequency, candidate counts, registry maintenance, memory and frame time."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "point_sounds_smoke with moving sources, blocked doors, removal and relocation."
deep_check: "compare active emitters and gains during periodic and immediate updates, map replacement and repeated room changes."
review: {"reviewer": "Claude subagent (Opus), fresh context", "model": "Claude Opus", "day": "2027-01-01", "sha": "229eb91abf7a", "verdict": "land", "check": ["drawn_height_smoke", "settled_drape_smoke", "room_ladder_smoke", "portal_draft_smoke"], "measured": "coming back to an area's music 37.6-72.1 ms before, at most 0.06 ms after; a bed 1.91 before, 0.17 after; this commit only repairs a test and measured nothing new", "remaining": "a real laptop log", "source": "storage/topics/hidden-list-0101/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "handed-over"
branch: "perf/245-sound-steps-0101@fe615dd22c6b115bc968fc4c85633941645e8d40"
worktree: "mume3d-far-inputs"
stage_note: "Landing gate 2027-01-01 23:2x on fe615dd22c6b115bc968fc4c85633941645e8d40: only old_kit_smoke (room 101801, on main, MAPEDIT.1857) and test_project_audit (ADR 0620's wording in the ledger, since mended, 27 of 27 pass in a rerun) were red. PERF.245 and PERF.323 land together on this branch."
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-far-inputs", "branch": "perf/245-sound-steps-0101@fe615dd22c6b115bc968fc4c85633941645e8d40", "started": "2027-01-01T22:21:57Z"}
---

# PERF.245 — Track marked sound nodes by room while preserving graph hearing
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

PointSounds scans marked nodes every half second and on room or map changes. Measure a live room-to-node registry for marked sources. Reuse keyed written sources and preserve RoomHearing traversal.

## Acceptance

- Preserve two graph rings and door effects including physically close disconnected rooms. Handle spawn, movement, destruction and map changes without stale or duplicate sources. Keep hearing and known routes topology-based.
- Reduce scan CPU with identical sound output. Record update frequency, candidate counts, registry maintenance, memory and frame time.

## Validation

- Fast check with point_sounds_smoke with moving sources, blocked doors, removal and relocation.
- Deeper check with compare active emitters and gains during periodic and immediate updates, map replacement and repeated room changes.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Note 2026-12-27

Asked by Performance neighbours (board 04ea3df86599): when profiling, time loop starts, available/resource checks and hearing traversal apart. Beds or points took 4 ms or more on 10 of 33 online steps (Blue Mountains halls, 1fc9736c61); in frame 17612 beds took 16.53 ms with only 3.66 ms of the frame's work blocked. Breakdown in docs/plan/performance-track.md, Online room entry review 2026-12-27.

## Independent review 2027-01-01 · ac66c4f8b2 · fresh sound reviewer, 1 January

- reviewer: fresh sound reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: ac66c4f8b2
- verdict: land
- check: bed_player_smoke
- measured: return to a bed 1.91 to 0.17 ms (68 returns), to an area's music 37.6-72.1 to 0.06 ms at most (7 returns), headless
- remaining: review's fixes 1 to 4 and 6 on the same branch: fewer kept music loops and their memory, Changelog, one dead line, two weak test lines; the first entry to an area still copies its mp3; the 16.5 ms frame was not reproduced
- source: <storage>/topics/sound-steps-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 308b3a5598 · Reviewer a9fa946a (sound steps)

- reviewer: Reviewer a9fa946a (sound steps)
- model: Claude Opus
- day: 2027-01-01
- sha: 308b3a5598
- verdict: land
- check: bed_player_smoke, music_player_smoke
- measured: coming back to an area's music 37.6-72.1 ms before, at most 0.06 ms after; a bed 1.91 before, 0.17 after
- remaining: first visit copies the mp3 and a return to the fourth-last area still seeks: PERF.322; the 16.5 ms frame was not reproduced
- source: storage/topics/sound-steps-0101/REVIEW.md, second look
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 229eb91abf7a · Claude subagent (Opus), fresh context

- reviewer: Claude subagent (Opus), fresh context
- model: Claude Opus
- day: 2027-01-01
- sha: 229eb91abf7a
- verdict: land
- check: drawn_height_smoke, settled_drape_smoke, room_ladder_smoke, portal_draft_smoke
- measured: nothing new: this commit repairs a test (an earlier wording here named a count of numbers that was not checked)
- remaining: a real laptop log
- source: storage/topics/hidden-list-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 229eb91abf7a · Claude subagent (Opus), fresh context

- reviewer: Claude subagent (Opus), fresh context
- model: Claude Opus
- day: 2027-01-01
- sha: 229eb91abf7a
- verdict: land
- check: drawn_height_smoke, settled_drape_smoke, room_ladder_smoke, portal_draft_smoke
- measured: coming back to an area's music 37.6-72.1 ms before, at most 0.06 ms after; a bed 1.91 before, 0.17 after; this commit only repairs a test and measured nothing new
- remaining: a real laptop log
- source: storage/topics/hidden-list-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb
