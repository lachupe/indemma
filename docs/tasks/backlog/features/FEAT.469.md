---
id: "FEAT.469"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Small fixes"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "indemma-libs:22ec3fba3378", "verdict": "land", "check": ["indemma-libs:TestNetRobust"], "source": "storage/small-fixes-1225/review-469.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "indemma-libs:feat/469-native-fuzz-1225@22ec3fba33789903c9301790632dc3b50ee9b1d2"
worktree: "mume3d"
stage_note: "reviewed LAND, ASan+UBSan ctest 38/38 passed (FuzzCoreInput 26.39s, TestNetRobust 12.59s)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d", "branch": "indemma-libs:feat/469-native-fuzz-1225@22ec3fba33789903c9301790632dc3b50ee9b1d2", "started": "2026-12-26T08:04:12Z"}
---

# FEAT.469 — ADR 0223 slice 2: a native fuzz of the core's telnet, GMCP and MCCP input in indemma-libs
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

A native fuzz in indemma-libs: random and mutated telnet (IAC sequences, SB without SE, huge SB), GMCP (bad JSON,
huge bodies, unknown packages) and MCCP streams into the core's input, under ASan/UBSan, for a fixed time in ctest and
longer by hand. Every crash found becomes a fix at its source.

## Acceptance

- The fuzz target runs in indemma-libs' ctest (short) and finds nothing after FIX.823.

## Validation

- check: indemma-libs:FuzzCoreInput
- ctest with the fuzz target under ASan/UBSan; a longer run's log kept.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.823
Blockers / unverified: none

## Refresh 2026-12-22

Ready: FIX.823 (native crash guards) is done, 1b2807aedc.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.

## Independent review 2026-12-26 · indemma-libs:22ec3fba3378 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:22ec3fba3378
- verdict: land
- check: indemma-libs:TestNetRobust
- source: storage/small-fixes-1225/review-469.md
- recorded_by: unregistered

## Handover 2026-12-27

indemma-libs landed 22ec3fba33 in e0c41bd on origin/main (8076c92517). Worktree mume3d-libs-469 and local branch feat/469-native-fuzz-1225 removed. Ready to close.
