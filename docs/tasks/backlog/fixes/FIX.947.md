---
id: "FIX.947"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "78da4f6c1e36 2026-12-05"
stage: "shots"
branch: "fix/instance-cache-1205"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.947 — instance_cache_smoke red: side pieces judged on the loader's layout before commit (PERF.54)

## Shots proof handoff 2026-12-07

The shots session has already recorded a successful proof in `claude/shots-proofs-1207` commit `381d5580d`: `proven: f346b0811c88 2026-12-07 body_scale_smoke,instance_cache_smoke,side_one_drawer_smoke`, with status done on that branch. The coordinator should integrate that result before scheduling any repeat.

For any remaining evidence request, the named rule is cached == fresh in Fornost after an edit, room 3855 (`instance_cache_smoke`), plus the committed edge-table and drawn-side checks (`side_one_drawer_smoke`). A still of room 3855 does not compare the two states.

This list records the existing handoff; proof execution and picture verdicts stay with the shots/proof session.

## Goal and scope

tests/instance_cache_smoke.gd went red on main with wide12bake (6382f829c): "cached == fresh in Fornost, kept through
the edit": room 3855 kept with 35 nodes, a fresh window's 34. Main with PERF.54's loader-thread edge read switched off
(opts.edges_read empty) passes all 65 checks, so PERF.54 (perf/freeze-edges) broke it.

Cause: PERF.54 created EdgeWays on the loader's thread and called use_baked() there, which stamps the baked table
with RoomDataCache.stamp_of() as it stood then: before commit() (seat_vertical bumps layout.version, forget_resolved
the overlay's count) and before finish_load() configures Discovery. Afterwards _baked_stamp never equals the current
stamp, so record() and door() ignore the bake's table for the whole session and compute every edge. Frames kept from
before the edit were built from computed records, the fresh window after the relayout (a new EdgeWays, read on the
main thread) from the baked table: room 3855 one node apart. A first fix that only made SidePieces judge on the
committed layout version stayed red (storage/jobs/icache-fix2.log).

Fix by rule: the loader thread only reads and parses (EdgeWays.read_ahead() keeps the parsed table unstamped,
SidePieces.read_ahead() the file); EdgeWays.use_baked() adopts and stamps it at the first EdgeWays.of() on the
committed map, as before PERF.54; SidePieces.of() judges on the main thread by the layout's version. The loader
callable may not call EdgeWays.of( or SidePieces.of( (facts edges.baked_in_use, forbid).

Fact and owner: new: edges.baked_in_use, owner src/shared/rooms/edge_ways.gd:use_baked; new: side_pieces.drawn_edges,
owner src/runtime/rooms/side_pieces.gd:of.

## Acceptance

- instance_cache_smoke passes on the shipped map.
- side_one_drawer_smoke (l): on the map loaded as the game loads it, EdgeWays.baked_current() holds, and the side
  pieces' drawn edges equal a table read and judged now.

## Validation

instance_cache_smoke and side_one_drawer_smoke on arch; quick gate.

## Decisions and evidence

storage/perf/perf-rest-1205/NOTES.md (the bisect run, storage/jobs/icache-b.log).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: branch fix/instance-cache-1205
Implemented: EdgeWays.read_ahead()/use_baked() adoption, SidePieces.read_ahead()/of() judging; contract (l); two facts rows.
Validation: instance_cache_smoke passed (65 checks, 528 s, was 787 s on main); side_one_drawer_smoke passed (18 checks);
body_scale_smoke: the "Into the Pony" sampling red stays (also on wide15bake without this fix), the 10 synthetic reds also on main
Next action: none
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture can show it: the words are a cached-vs-fresh node count of room 3855 after an edit (35 vs 34 nodes); the four pictures of 3855 (play-north, play-south, overview, close) show one still state of the walled yard, nothing of the cache before and after the edit
Missing view: no room view answers it: prove by tests/instance_cache_smoke.gd ('cached == fresh in Fornost, kept through the edit', room 3855) on the landed main
