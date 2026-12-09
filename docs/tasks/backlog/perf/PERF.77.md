---
id: "PERF.77"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.77 — Planes and faces: the whole-map passes after the tiles run per piece on the pool, not on one core
## Goal and scope

In release stage 1 the planes and faces stage took 331.9 s at 1.5 cores of 12. The tile solve is parallel (109 s); the passes
round it run on one core over the whole map, each reading the land the pass before left: side facts and side kinds, the joins
between water reaches, sheet beds, pits, banks, closed and exit sides, arches, word cliffs, massifs. The join already keeps its
results as pieces (stage 2: banks 12/16 kept, ways 301/301, mouths 288/288); the others do not.

Wanted: a profile of the stage first (which passes hold the time), then the heavy passes cut into pieces that run on the
existing pool (`bake/piece_runner.py`) and are kept in the piece store like the join's. The bake uses processes, not threads:
there is no lock to remove; the cost is serial code and copying between processes.

Owned paths: the planes and faces stage and its passes (`bake/planes_faces.py`, `bake/water_joins.py`, `bake/banks.py`, `bake/face_kinds.py`).

Fact and owner: none new.

## Acceptance

- The profile (per pass: seconds, cores used) is written into this ticket.
- The stage's wall time on the test machine at least halves on a cold bake, with the same outputs.
- No pass reads another pass's half-written land: the order between pieces is stated and checked.

## Validation

The Python tests of the touched modules; one cold and one warm release bake compared with the bake before; timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 1: "clock after the planes stage: planes_faces_stage 331.9s x1.5"; stage 2 clock lines list the serial parts at x1.0. The reading of which passes are serial comes from the clocks, not from a profile. Related: PERF.76.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: profile the stage
Blockers / unverified: none
