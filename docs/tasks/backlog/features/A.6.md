---
id: "A.6"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6485-6494"
closed: "2026-10-29"
---

# A.6 Anachronisms and miscasting in models and terrain

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6485–6494

- **A.6 Anachronisms and miscasting in models and terrain** (F H · U M · I M · C M) *user asked, 2026-10-03*.
  Go through every model, prop, texture and terrain material in use and check it against the Third
  Age look: anything modern or out of period (clothes, tools, firearms, lamps, glass, machinery,
  modern building parts) and anything plainly miscast (anime or big-headed cartoon bodies, flashy or
  too bright colours, sci-fi or high-fantasy trim). For each hit: replace it at once where a fitting
  model or material is already on disk (with a CHANGELOG entry and the reason); otherwise flag it in a
  list (`archive: models/model-audit.md (git tag docs-archive-2026-10-21)`: asset, where it is used, what is wrong, proposed replacement or pack to
  fetch). Judging from files and `tools/model_report.gd` is headless; looking at the models on screen
  (the demo studio, 7.14) is *screen*, so ask first. Feeds A.1 (packs to fetch), A.3 (Traveller_Female,
  the Standout 7 Healer) and 7.11.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
