---
id: "FIX.909"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3c993c099c0f 2026-12-04"
stage: "shots"
prove_by: "layout_pipeline_smoke,way_records_smoke"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.909 — layout_pipeline_smoke red since way-records-795: the test's reference loader did not set the loader's way-records meta
## Goal and scope

`tests/layout_pipeline_smoke.gd` has been red on main since 2026-12-02 20:44 (the merge of fix/way-records-795, 2f639d678), in every fresh
worktree: "every space has the same parent, display and transform" (the found-layer spaces a-dark-pit, a-deep-and-dark-chasm, ...),
"the 50 rooms stand, rise and deck the same" (weathertop-2) and "the fingerprints of the two are equal". It runs only when map code
changes, so packages without map code never saw it; it first showed in a gate on 12-03 13:06 and was blamed on whichever branch touched
src/shared/map (the minimap stack, wide2bake's culprit tool).

Cause (bisect on arch, first-parent main, job lplbisect, one reused fresh worktree: green 0252c62ca 12-02 20:44, red 2f639d678): since
way-records-795 `LayoutPipeline.load()` marks the catalogue as a map laid out (`catalogue.set_meta(WayRecords.LAID_MAP, true)`), so
`RoomLayout` reads the ways up and down from the bake's records (WayRecords.applies(), data/world/ways.json.gz). The test's `reference()`
is a hand copy of MapExplorer's loader order and never set that meta, so it computed the ways with the rules: the two paths part in
exactly the spaces with vertical ways, and in the fingerprints. The drift is in the test's copy; the loader is right. A checkout whose
ways.json.gz equals the computed ways passes (the coordinator's), a fresh worktree with the shipped records does not.

Fix at the source (principle 1): the metas of a laid map have ONE place, `WayRecords.mark_laid()` over `WayRecords.LAID_METAS`;
`LayoutPipeline.load()` calls it and so does `reference()`. A guard in the smoke compares the metas of the loader's catalogue with the
reference's, so a meta added to one path and not the other fails the test at once.

Fact and owner: none new (the way records' reading, `WayRecords.applies()`).

## Acceptance

- `layout_pipeline_smoke` is green on main in a fresh worktree; the loader and the reference copy carry the same catalogue metas
  (a test pins it).

## Validation

`tools/quick_gate.sh layout_pipeline_smoke way_records_smoke` in a fresh worktree after `worktree_setup.sh`, `store.sh pull` and an import.

## Decisions and evidence

Evidence: arch `storage/jobs/lplbisect.log` (the bisect steps), the failing gates `storage/tmp/indemma-gate-2466993` (12-04 13:06) and
`indemma-gate-3045285`. The minimap stack's A/B on arch (`abminimap`): plain origin/main 1f3acd700 in a fresh worktree was red too.

## Handoff / resume

Updated: 2026-12-04 (laptop baker)
Commit: branch fix/lpl-way-records-meta
Implemented: `WayRecords.mark_laid()` and `LAID_METAS`; `LayoutPipeline.load()` and the test's `reference()` call it; a meta-equality guard.
Validation: see the hand-over line.
