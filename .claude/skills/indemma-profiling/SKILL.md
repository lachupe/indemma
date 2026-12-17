---
name: indemma-profiling
disable-model-invocation: true
description: >-
  Measure Indemma performance (fps, frame time, GPU passes, stutters): perf_quick.sh before and after a change, Tracy
  captures, perf tours, gdlint. Use for PERF tickets, "is it faster", "why does it stutter", a frame-time or GPU
  number, or a gdlint finding in the gate.
---

# Profiling

Runs: this session for one measurement; a fresh Opus worker for a stutter diagnosis ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands, examples and traps: docs/manual/profiling.md; frame probes: docs/manual/store-and-machine.md "Probes".

1. One number before and after: `tools/perf_quick.sh --room=ID --seconds=10 --label=NAME-before`, same again `-after`; summary in `<storage>/perf/quick/...`. Run twice on a machine's first run (shader compile). Exit 75: a package runs there; wait (`tools/wait_for.sh`), never measure beside it.
2. The test machine's Xvfb caps near 50 fps: compare its frame-time tail and GPU table, not its fps. Long runs: `perf_tour.sh`, with the renderer chosen on purpose (it draws Mobile unless `--method=forward_plus`); a landing's "before" is the previous line of `.git/landing.log`, never `SHA^` (manual "Comparing two commits").
3. Stutters: Tracy zones (build once on the test machine, capture with no viewer, look on the user's machine: manual "Tracy").
4. `--headless` measures the scripts only (no GPU numbers).
5. gdlint runs in the quick gate on changed `.gd` files and fails only past `tools/gdlint_baseline.json`; gdformat only reports.
6. A timing check warns, never fails (AGENTS.md principle 2); put numbers in the ticket, not in a test.
