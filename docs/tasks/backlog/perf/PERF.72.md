---
id: "PERF.72"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.72 — The write to MUME never blocks a frame (put_partial_data with a hold-back)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

CoreTransport.pump() (src/runtime/session/core_transport.gd) writes to MUME with `peer.put_data(out)` on the main thread
each frame. put_data loops until every byte is taken: with the send buffer full (a link that stopped acknowledging) it waits,
so a dead link freezes the game instead of showing "link lost". Rare, unbounded. Fix: put_partial_data and keep the rest for
the next frame (a hold-back buffer exists), or the link thread of PERF.50 part (e). Engine behaviour on a full buffer in
4.7.2 is unverified.

Fact and owner: none found for the write; `tools/facts.py who link`

## Acceptance

- A peer that stops reading never holds a frame: the unsent bytes wait, and the link's state says so.

## Validation

A smoke with a local peer that accepts and never reads: frames keep coming while megabytes are queued.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L9, row 14. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures
