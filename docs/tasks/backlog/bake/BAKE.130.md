---
id: "BAKE.130"
kind: "bake"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.605"]
owner: "unassigned"
closed: "2026-12-30"
superseded_by: "FEAT.586"
---

# BAKE.130 — Bring found refresh and readings’ sides into the piece store (1 and 1s)
## Goal and scope

A normal `bake/release.sh --run` enables both steps. Step 1 calls `tools/found_refresh.sh` and 1s calls
`tools/readings_sides.py`. Both write tracked layers outside the folder checks. A trial output and the
`--no-found` used by `tools/land.sh` skip both. The measured `try-all` also skips them because they are
in `bake/step_folders.py`'s `OUTSIDE`. The package has a separate `phase_found` in `tools/land_package.sh`.
Part of FEAT.586.

## Acceptance

- Move derivation into Python steps 1 and 1s with declared inputs, distinct owned pieces and independent
  resume. Remove both from `OUTSIDE`. Feed 1s the found results it needs. Keep flagged-change review,
  refusal and acceptance with the designated found writer. Only that writer may update `data/overlays/found.json`.
- Stop ingest from seeding generated entries from `found.json` and `readings_sides.json`. Move
  `bake/inputs/spaces.py`, sides derivation, layout, overlay loading and freshness checks to pieces.
  Preserve the accepted inputs, spaces, facts, paths, rectangles and blocked sides. No bake writes or commits
  these layers. Game data leaves as final binaries only.
- Separate approval from computation in both landing scripts. A landing must run or validly reuse both
  steps even when refresh is suppressed. Prove a changed input reaches each affected step on the actual
  landing path. No second writer or silent reliance on an old layer.

## Validation

Only after conversion, set `work` to a prepared scratch run with the accepted inputs and matching ingest
store. Run 1 before 1s. The old commands can write tracked files.

```sh
python3 -m bake.step_folders try 1 --work="$work"
python3 -m bake.step_folders try 1s --work="$work"
```

Compare accepted found and side answers with the current writer on identical inputs. Test a refused change.
Exercise default release, trial, `try-all` and the package-to-landing invocation, including the replacement
for today's `--run --no-found`. Check the run records and that the bake leaves the tracked layers untouched.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

See [ADR 0346, Decision](../../../adr/archive/0346-every-bake-step-reads-only-its-in-folder-and-writes-only-its-out-folde.md#decision)
and `bake/release.sh` for the different skip conditions.

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none

## Superseded 2026-12-30 by FEAT.586

Decided the other way under this ticket's old number: 08a802e6ba (FEAT.605, ADR 0352, 2026-12-13) took steps 1 and 1s out of the release bake. found.json and readings_sides.json are made while authoring; the bake only checks that they are fresh (bake/release.sh, bake/layout_py/found_fresh.py) and the package refreshes them in its own phase.
