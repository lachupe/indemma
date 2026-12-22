---
id: "P.5"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4747-4759"
closed: "2026-10-29"
---

# P.5 Figures (B5)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4747–4759

- **P.5 Figures (B5)** (F H · U L · I M · C M). Pool built rigs per model, then bake the retarget
  per rig (it costs 0.02-0.04 ms per figure per frame). A model's first use costs about 70 ms; the
  first load of each kit piece was never isolated. 30 standing figures add 2.2-3.3 ms and about 560
  draws.
  - **The zones' models ahead** (the user, 2026-10-02: "We actually know all of the mobs that ever show up in
    different zones ... models may be preloaded"; `archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)`, "The zone's models ahead").
  Done 2026-10-01/02 (`ZoneModels`, seed `data/mobs/zone_models.json`, `ZonePreload`, `RigPool.warm()`); history in docs/history/todo-done-2026-10.md.
    Left: a walk of real zones *live* (`docs/live-checklist.md` N); rooms without an area on the map (4,348) file
    nothing: Room.Info's area could name their zone; the seed's names are the database's, not Room.Chars' own
    spelling, so a kind with several models may be seeded with another of them; the seed is refreshed by hand
    (`tools/import_mobs.py` says so when it ends); pinned scenes are never let go (as for every model met); a
    merge is not idempotent (a file merged twice counts twice).
  - **Done 2026-10-02**: figures pooled (38c0bf8e) and each zone's models preloaded from play and a seed (4ac30dde); left: a real zone walked live, and the arrival's own 4-6 ms.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
