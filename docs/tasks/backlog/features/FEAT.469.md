---
id: "FEAT.469"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

ctest with the fuzz target; a longer run's log kept.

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
