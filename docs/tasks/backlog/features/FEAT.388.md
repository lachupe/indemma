---
id: "FEAT.388"
kind: "feature"
status: "superseded"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "PERF.110"
closed: "2026-12-21"
---

# FEAT.388 — Measure and safely reuse unchanged release edges

Type: research
Depends on: FEAT.389
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

Measure the edge export in `bake/release.sh`. Evaluate a reusable result keyed by every input, producer and setting affecting that export. Use the ordinary export on a miss or an unverifiable result.

## Acceptance

- Identify the authoritative inputs and measure cold and warm wall time separately.
- An unchanged fixture can reuse equivalent output. Changing a relevant input or producer invalidates the result. A corrupt or incomplete cached file falls back to generation.
- Demonstrate output parity with the uncached path before enabling reuse on a real package.

## Validation

Compare fixture outputs and run the existing semantic bake comparison where appropriate. The coordinator schedules any real bake as ordinary work.

## Decisions and evidence

The edge step took roughly 200 seconds in several recent releases. FEAT.163 and FEAT.107 cover existing incremental baking. This is the first follow-up experiment after baseline collection.

## Handoff / resume

Use the pilot measurements to decide whether to enable the experiment.

## Superseded 2026-12-21 by PERF.110

Research question answered: PERF.110's closure records an unchanged replay of step 3 in 1 s. Audit 2026-12-21, reviewed by Fable.
