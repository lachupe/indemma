---
id: "FIX.1180"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
worker_size: "medium"
verification: {"test": "The planes code record names every module its forked children read, and old-code pieces are not read back"}
topic_plan: "self"
fast_check: "tests/test_piece_code.py and tests/test_planes_tiles.py"
deep_check: "After the bake land and water files are byte-equal to the last release and a second bake solves no tile"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1180-piece-code-keys-1221"
worktree: "mume3d-f1180"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1180", "branch": "fix/1180-piece-code-keys-1221", "started": "2026-12-21T20:39:04Z"}
---

# FIX.1180 — Bake piece keys hash what a piece reads but not the code that makes it
## Goal and scope

Request: the coordinator, 2026-12-16, on feat/517-mask-needles-1216: "bake piece keys hash only what a piece reads, not the code that
makes it, so a primed store hands back pieces made by old code ... fix at the source: the key includes the producing code's hash".
Outcome: every bake piece's key (its digest) includes the hash of the code that produced it, so a code change recomputes the pieces it
touches and a primed store never hands back a result of old code. The hand-kept version strings in the keys go.
Depends on: none
Constraints: ADR 0314 / 0324 / 0355 (the one code rule: bake/shared/code_ran.py records the code a step ran; a step's record is its
freshness key); FEAT.517 B1 (pieces: "a bake on a primed store gives the bytes a bake on an empty one gives").

Fact and owner: new fact (the piece key covers its producing code); owner proposed bake/shared/surface_pieces.py:Hasher and
bake/shared/step_pieces.py, fed by bake/shared/code_ran.py.

Seen on 2026-12-16 (feat/517-mask-needles-1216 changed the code of these producers, not their inputs):
- surface crag bands (bake/surface/surface_blades.py crag_all(), Hasher(C.box, rows, columns, j0, j1, a, b));
- surface blade bands (surface_blades.py unblade_all(), Hasher(rows, columns, j0, j1, u0, u1, ring));
- water windows (bake/water/water_pieces.py, Hasher(VERSION, ...); water_verdict.py "water-window-1");
- sheet beds (bake/water/water_verdict.py, Hasher("water-sheet-1", ...));
- likewise the borders (surface_borders.py) and the rivers and drains (surface_rivers.py).
Only a hand-bumped version string keeps old pieces out today; whether a step's changed code record also clears its piece kinds is
unverified (check first: if the store drops a step's kinds when its record changes, say so and close as not a bug, else fix).

## Acceptance

- A change to the code a piece's producer runs (a function it calls) makes the next bake recompute that piece; an unrelated code change
  does not.
- No hand-kept version string remains in a piece key.
- A bake on a primed store gives the bytes a bake on an empty store gives, after a code change.

## Validation

A Python test on a made-up producer: prime the store, change a called function, the piece is recomputed; change an unrelated module, it
is read back (tests/test_surface_pieces.py or a new test).

## Decisions and evidence

- Filed by the FEAT.517 needles worker at the coordinator's ask; storage/branch-review-1216/d-517-notes.md.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: check whether a step's changed code record clears its piece kinds; then key the pieces by their code
Blockers / unverified: until fixed, the landing bake of feat/517-mask-needles-1216 must not read old surface and water pieces
