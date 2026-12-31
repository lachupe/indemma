---
id: "PERF.69"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.69 — The ground base is never waited for on the main thread (GroundTakeup base_waits)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

GroundTakeup.take_built(wait=true) (src/runtime/ground/ground_takeup.gd) drains the base worker on the main thread
(`jobs.drain(); jobs.poll(1 << 30)`), called by WorldTerrain.keep_base whenever the base was not deliberately deferred. The
counter `base_waits` exists; no measure is in docs/perf. Fix: always defer (the ask_later path that keeps the old base drawn),
delete the wait branch.

Fact and owner: none found; the land's base is WorldTerrain's

## Acceptance

- take_built has no wait branch; `base_waits` is gone or always 0.
- After a map load, relayout or discovery-mode change the old base stays drawn until the new one arrives.

## Validation

Read `base_waits` from one tour first (how often it waits today); then a rule smoke that keep_base never drains.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L4, row 7. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

## Closing reason 2026-12-31

In the game since a88bb986c6 (FIX.1617): the land no longer waits for its base job.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
