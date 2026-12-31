---
id: "PERF.107"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.107 — Why the Windows machine fills 4x slower than the test machine: CPU, graphics settings, background threads
## Goal and scope

The user's Windows machine (weaker CPU, RTX 5060 Ti, more graphics settings on) built the Halls in 16.7 s against 3.6 s on the test machine. Read the new Built line (frames, fill run vs allowed, frames short waiting for plans) from one run there at the same start, with the graphics settings noted; then decide: CPU-bound (fewer props at that detail, the steps above), waiting on background threads (pool priority, plan workers), or settings.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- The cause named with numbers from the user's log, and the ticket for it filed or chosen from this track.

## Validation

The user's log from one run; no code until the cause is known.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)

## Closing reason 2026-12-31

Overtaken: seen on release 0.2.0 on 12 December, before the loading was rebuilt. The cause was never found. The user's slowdown on Windows after Noc (30 December) is looked at separately with new frame records; open a new ticket if a current release still loads slowly there.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
