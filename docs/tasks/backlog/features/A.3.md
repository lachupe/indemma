---
id: "A.3"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6458-6480"
closed: "2026-10-29"
---

# A.3 Decisions

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6458–6480

- **A.3 Decisions** *user*:
  - Traveller_Female wears a short top and shorts, yet is still first for elf and half-elf women
    and preferred for rangers. Keep her, drop her, or move her down?
  - Women are offered the realistic Quaternius bodies and the big-headed Standout 7 Healer in one
    list.
  - The Witch is labelled CC-BY 3.0 on poly.pizza, though her pack is CC0. Until that is settled,
    credit "Witch by Quaternius (poly.pizza)".
  - **Bestiary Puglin is committed, although QAL v1.0 §3a forbids redistributing the files.**
    Nothing uses it. Drop it, or gitignore it and install it by script like the town pack. Its
    provenance entry says "custom", and its licence file is not beside it.
  - Standout 7 licences are unrecorded; by the user's word they are assumed free until the
    repository goes public. The CC0 for King and Medieval_Woman came from notes, not the vendor
    page, and the Items pack's URL was never fetched.
  - The heightmap data's licences: the ME-DEM's origin is uncertain, and ME-GIS asks users to
    request permission. Neither is in provenance.
  - Blender 5.2.2 LTS is installed in `~/opt/blender` (2026-09-29, docs/models-pipeline.md). The
    .blend-only models it unlocks: Cethiel's dragon is converted and staged (four clips), the Wolf
    too; the Forest Monster is a .7z and the machine has no 7z; the boar and the raven are not
    staged yet.
  - The unused `_RM` animation copies and `Mannequin_F.glb` are committed.
  - Accept or undo the edits made outside their owners' files in the creatures round (the banner
    dye in `map_props.gd` `kit_piece()`, the edits to `tools/model_report.gd`, and the new
    `tools/make_silhouettes.gd`), and the hand assignments made at 00:40 in `data/mobs/mobs.json`.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
