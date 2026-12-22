---
id: "BAKE.121"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.311"]
owner: "unassigned"
---

# BAKE.121 — Fast development cycle: local bake by changed tiles, land the verified trial
## Goal and scope

The user, 2026-11-17: "why development takes so long ... a lot of iterations, build-bake, build-bake ... bake takes often full 40
minutes". The cycle the user wants (asked first on 11-09, FEAT.222):

1. develop, apply map edits;
2. a quick, LOCAL bake, no tests at all;
3. quick screenshots: was the goal reached;
4. if so, the quick python tests;
5. the bake checks on that same output, no new bake;
6. land it, or iterate: no hand-over to a coordinator who bakes and checks it all again.

What stops it today (measured 2026-11-17):
- A trial land bake (tools/preview_bake.sh --steps=land) took 70-148 min (preview stamps: me854 93 min, trivial 70, sockets 148;
  slot waits included), longer than a package (about 40: edges 3.5, land 16, world 8.5, verify 5). Only edges (--rooms) and
  sides (about 1.5 min) are local; the land bake is map-wide except a plain height edit (bake/touched.py, FEAT.163 step 3).
- Every landing bakes again in the landing worktree on origin/main and checks again (land_package.sh step 6), so the
  verified trial is thrown away.
- Trials are refused while a package runs (godot_slot.sh --package), so sessions wait a package out before any look.
- Sessions therefore skip the trial ("no preview, nothing seen in the game") and the package bake is the first look:
  one 40-minute package per look.

## Plan (three parts, each its own branch)

A. Local land bake by changed tiles ("maplets"). Generalise bake/touched.py from height edits to every input:
   - the map-wide solves (fit, room heights + story, room_planes.solve, side kinds) still run whole (they are seconds to a few
     minutes), but their per-room / per-cell results are DIFFED against the kept bake; a room or cell whose result is equal
     (exact, or under a tolerance already used: 1 mm, PLANE_TOLERANCE) is not touched;
   - the touched set grows by the reach of each later stage (MARGIN_CELLS, water reaches), as touched.py does;
   - each later stage (fine_field surface tiles, planes 35-cell tiles, paint, faces, water verdict) re-solves only the tiles
     the touched set meets and links the rest from the kept bake; EARLY CUT-OFF: after a tile is solved, its output (and the
     boundary it hands its neighbours) is hashed and compared with the kept tile; equal = the chain stops there, the tiles
     after it are not redone;
   - the proof: the same bytes as a full bake on the same inputs (the incremental release already holds this rule,
     docs/current/bake-pipeline.md "The incremental release"); a nightly full-vs-local comparison.
   Target: a map edit or a land/mouth rule change touching a few areas bakes in minutes, not an hour.
B. Land the verified trial. land.sh accepts a preview output whose preview.stamp head is the branch head, whose branch
   contains origin/main, and whose --verify passed: it commits/pushes those outputs (store push included) with no new bake and
   no second check run. When main moved since, it rebakes only what main's change made stale (part A), never the whole map.
   Landing stays serial (one at a time, the queue); the coordinator keeps order, not the bake.
C. Trials beside packages. A preview bake on its own scratch output runs beside a package at lower priority within the
   slots kept for the package (as plain tests do since 1bcffadc6), instead of being refused.

## Acceptance

- A one-area map edit: preview bake (land) in <= 10 min on arch, the same bytes as a full bake of the same inputs.
- A branch with a passed --verify at its head, on current main, lands in minutes with no bake in land.sh.
- A preview bake started during a package runs (slowed), not refused.
- docs/manual and AGENTS.md "Verify" describe the one cycle: local bake -> pictures -> python tests -> --verify -> land.

## Validation

Part A: tools/preview_bake.sh on a recorded one-area map edit, timed; bytes compared with bake/release.sh --full --out on the same
tree. Part B: tests for land.sh's stamp rule (head, contains main, verify passed) and a dry-run landing. Part C: tests in
tests/test_godot_slot.py.

## Decisions and evidence

- Filed by the desktop coordinator on the user's word ("Write the ticket"), 2026-11-17.
- Existing pieces to build on: bake/touched.py + bake/planes_keep.py (height edits: rooms moved >= 1 mm, grown 32 cells, the
  surface and planes tiles they meet); --surface-cache (surface tiles reused when their constraints are the same); kept
  release / kept trials and bake/stale.py plan (stage-level skip / --from-stage); preview.stamp (head, tracked-diff hash).
- The planes tiles form a near chain (each held at the land round it, north to south): without the early cut-off one changed
  tile redoes every tile after it.

## Handoff / resume

Updated: 2026-11-17 Europe
Commit: none (ticket only)
Implemented: nothing yet
Validation: none
Next action: price part A (workers, model, time) and ask the user to start
Blockers / unverified: the timings above include slot waits; measure a preview land bake alone first
