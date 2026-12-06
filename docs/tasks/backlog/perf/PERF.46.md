---
id: "PERF.46"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.46 — perf_tour runs the Mobile renderer by default: Forward+ features (Lighting rows) measure nothing
## Goal and scope

`tools/perf_tour.sh` runs the Mobile renderer unless `--method=` is given (tour.txt: `ENV ... method=mobile`). The Lighting rows
(FEAT.373: SSAO, SSIL, SDFGI) draw only on Forward+, so a tour measured them as nothing; the 2026-11-27 switch runs reported
"SDFGI +2 ms GPU" from noise. Make the renderer a deliberate choice: Forward+ by default for desktop presets (the game's own
choice there), or a required flag, and the method in the run label and the TOUR line.

## Acceptance

- A perf_tour run states its renderer in its TOUR line; Full/Balanced runs on a Forward+ machine use Forward+ unless asked otherwise.
- perf_tour refuses or warns when a setting it is asked to measure draws nothing on the chosen renderer.

## Validation

One tour per method; check the TOUR line and tour.txt.

## Decisions and evidence

- Mobile (switches-67841b234.log) vs Forward+ (switches.log, a57b46ef5, 5 runs) in `~/mume/storage/perf/train-2026-11-27/`: on Forward+ the GPU cost is
  SSIL +5.3 ms, SDFGI +3.5 ms, SSAO +1.8 ms; on Mobile none is real.

## Handoff / resume

Updated: 2026-12-05
Commit: branch perf/46-renderer
Implemented: perf_tour.sh, perf_quick.sh and batch_captures.sh default to the game's own renderer (tools/game_renderer.sh reads project.godot); the tour's first line names it; --method= still overrides; a Python rule test fails on a hard-coded default.
Validation: tests.test_tools_conventions, bash -n; no tour run (machine busy).
Next action: one tour per method when the machine is quiet; the "warns when a setting draws nothing" acceptance is not done.
Blockers / unverified: no perf_tour run.
