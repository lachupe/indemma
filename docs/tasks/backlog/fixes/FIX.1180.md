---
id: "FIX.1180"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"test": "The planes code record names every module its forked children read, and old-code pieces are not read back"}
topic_plan: "self"
fast_check: "tests/test_piece_code.py and tests/test_planes_tiles.py"
deep_check: "After the bake land and water files are byte-equal to the last release and a second bake solves no tile"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "516e10dfbc3d 2026-12-22"
landed_work: "4fbc762fd7e1"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1180 — The planes' forked tiles lose part of their code record, and borrowed surface objects skip the code check
## Goal and scope

Goal: an edit to any code a stored piece was made by makes the next bake make that piece again, and no step reads back a piece of other
code. Retitled 2026-12-21 (was "Bake piece keys hash what a piece reads but not the code that makes it").
Finding: the filed claim is refuted. A step whose recorded code changed reads none of its own kinds back (bake/shared/dirty.py kept_bytes()),
so the kinds listed below were safe. Two real holes gave the same symptom:
- the planes' tile and window processes (bake/planes/planes_faces_stage.py) ended without code_ran.settle(), so modules they read only
  for a value were missing from the planes' record (blade_census.py, face_parts.py and ditch_spec.py in two real stores);
- constraint_pieces.Readback gave land_features, room_planes and paint_stage the surface's objects with no check of the surface's code.
Owner of the fact: bake/shared/code_ran.py hand_up() (facts.json bake.code_a_piece_ran). No code goes into the hashes: e89da5a1b1 took it
out under ADR 0314 / 0324, and that stands.

As filed:

Request: the coordinator, 2026-12-16, on feat/517-mask-needles-1216: "bake piece keys hash only what a piece reads, not the code that
makes it, so a primed store hands back pieces made by old code ... fix at the source: the key includes the producing code's hash".
Outcome: every bake piece's key (its digest) includes the hash of the code that produced it, so a code change recomputes the pieces it
touches and a primed store never hands back a result of old code. The hand-kept version strings in the keys go.
Depends on: none
Constraints: ADR 0314 / 0324 / 0355 (the one code rule: bake/shared/code_ran.py records the code a step ran; a step's record is its
freshness key); BAKE.123 B1 (pieces: "a bake on a primed store gives the bytes a bake on an empty one gives").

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

- Two tile processes record the code files one process records.
- An edit to a function a piece's producer calls makes the next run make that piece again; an unrelated edit makes none.
- A step that borrows the surface's constraint objects reads none back when the surface's recorded code is not the code here.
- No hand-kept version string remains in a piece key.
- After the bake: land and water files byte-equal to the last release; blade_census.py and ditch_spec.py in the planes.land and
  planes.world code sets; a second bake with no change solves 0 tiles.

## Validation

- tests/test_planes_tiles.py, tests/test_code_ran.py, tests/test_piece_code.py, tests/test_constraint_pieces.py, tests/test_fact_owners.py
- After the bake (waits): the byte comparison, the two code sets and the second bake above.

## Decisions and evidence

- Filed by the BAKE.123 needles worker at the coordinator's ask; storage/branch-review-1216/d-517-notes.md.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: check whether a step's changed code record clears its piece kinds; then key the pieces by their code
Blockers / unverified: until fixed, the landing bake of feat/517-mask-needles-1216 must not read old surface and water pieces

## Handoff 2026-12-21

Branch fix/1180-piece-code-keys-1221 @ 691edfa8a9, pushed, three commits. Ran: the Python tests by module (all green), no gate, no Godot, no bake. settle() costs about 0.17-0.23 s a tile and 0.04-0.06 s a window on the made-up map (1.1 s and 1.0 s before the parent closed its record ahead of the forks). Waits: quick_gate --landing, one independent review, the bake and its byte comparison. The older Handoff / resume section below predates this work.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
