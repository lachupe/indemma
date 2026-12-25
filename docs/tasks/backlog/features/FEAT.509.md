---
id: "FEAT.509"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.509 — Rename the made-for library models after the mobs they were made for (after pool membership as data), with the next update's creatures pack
## Goal and scope

The user, 2026-12-05, on the 12 made-for questions (rename question: "option 1 (pool membership as data, then plain mob names) ... and with the next MAJOR base?"): "decisions - all as recommended".
And earlier the same day: "Also possibly add a fix into the models import skill - rename the files to the target mobs
name. May be we should retrospectively rename the library entries also."

Rename the 153 made-for models (152 bound, Sable_Steed waiting) after the mob or notable their history says they were
made for, by the plan in storage asset-audit/rename-plan.md: one tool, `tools/made_for.py rename OLD NEW` (and `--all
PLAN.tsv`), moves the GLB, its .import, its extracted textures and texture tiers, rewrites every tracked reference,
and records `former_names` in data/asset-provenance.json and the binding. Nothing is deleted from the store or keep/.
After FEAT.508 (otherwise a rename takes a body out of its pool). Timed with the next update's creatures pack (a
MAJOR base preferred: renamed paths change the pack).

Fact and owner: the model a mob is drawn with: MadeFor (made_for.gd) over data/mobs/made_for.json (unchanged; paths only).
Related: FEAT.507; FEAT.508 (first).

## Acceptance

- No tracked file names an old stem after the rename except `former_names`; tools/made_for.py check, asset_census
  check and texture_imports check pass; tools/assets.py find finds a model by its old name.
- The store keeps the old paths in older pack versions; keep/ untouched.

## Validation

A rename test on a made-up model in a temp tree (tests/test_made_for.py); quick_gate with made_for_smoke.gd.

## Decisions and evidence

- The user, 2026-12-05, on the 12 made-for questions (rename question: "option 1 (pool membership as data, then plain mob names) ... and with the next MAJOR base?"): "decisions - all as recommended".
- Plan, references per model and the tool's design: storage asset-audit/rename-plan.md.

## Handoff / resume

Updated: 2026-12-05 (CET)
Commit: none
Implemented: none
Validation: none
Next action: wait for FEAT.508 to land; then build the rename tool and run it on one pack first
Blockers / unverified: FEAT.508

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.508
