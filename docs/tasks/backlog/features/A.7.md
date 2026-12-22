---
id: "A.7"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.7"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6495-6509"
closed: "2026-10-29"
---

# A.7 Very low-quality models

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6495–6509

- **A.7 Very low-quality models** (F H · U M · I M · C M) *user asked, 2026-10-03*. Find the models
  that look too crude beside the rest: too few polygons, no or broken textures, silhouettes and mounds
  standing in for real creatures (the kraken draws `silhouettes/mound.tscn`, A.2, docs/model-coverage.md),
  wrong scale, missing clips. Replace where something better is on disk; otherwise list them with the
  replacement wanted in the same `archive: models/model-audit.md (git tag docs-archive-2026-10-21)`, so the list for packs to fetch or buy (A.1) grows
  from it. Same *screen* rule as A.6.
  **Audit from metadata 2026-10-04** (`archive: models/model-audit.md (git tag docs-archive-2026-10-21)`; headless, nothing drawn or changed): 21 of 58 archetypes
  have no model of their own, 10 drawn as silhouettes (beast/kraken mound, dragon, demon, snake, bat, fish, crawler,
  vapour, fowl, undergrowth) and 11 by borrowed bodies (bear and warg as the wolf, boar as the pig, giant as the thug,
  wose as the monk, hobbit as the adventurer, birds as the eagle, small beasts as the rat); the lowest models in use are
  the farm animals and the wraith (about 600 triangles), then the golems and the stone troll (about 1,200). The
  bought Low World kit was installed the same morning (bear, boar and rabbit models of their own; 18 archetypes left
  without one). Left: pictures of the section 2 and 4 models
  with the user's go-ahead, and the replacements.

## Handoff / resume

Updated: 2026-10-22 (Europe/Berlin), branch `assets/refinish-1024` (desktop worktree `~/mume/mume3d-refinish`).

- **Done (the user, 2026-10-22: re-finish locally, no Meshy/Tripo):** 112 creature bodies (110 Meshy, Ranger_Tripo,
  Durins_Bane_Tripo) re-finished from their originals in keep/ with family.json's creature finish
  (`--smooth --texture 1024`) plus each recipe's recorded flags; image names and sidecars kept (PNG where they were
  PNG), the 110 Low copies rebuilt at 256 px from the new geometry. Store c8685291 (creatures, texture_variants).
  Size, triangles, bones and mesh count match the old models; before/after sheets, the plan with every source and
  flag, and the gate logs are in `storage/refinish-1024-2026-10-22/` on the desktop.
- **Left:** 25 Tripo creatures (512 px, already smooth) made by their own clip scripts (tripo_body_clips.py,
  tripo_quadruped_retarget.py, tripo_spider_clips.py, tripo_tentacle_clips.py, smob_mithnaur_clips.py,
  smob_scaly_beast_clips.py; Ladybird_Tripo by ladybird_variant.py from the beetle). Their script flags were never
  recorded (a guess per model is in the plan); redo each with `--texture 1024` and compare as above. Not looked at in
  the game, only in Blender stills.
- **Found on the way:** the creatures-night animals' `--tris` counts and the fish's `--turn -90` had not been
  recorded (now in that pack's provenance note). After taking main's data/store.json in a merge, `store.sh pull
  --local` puts main's old pack back over local changes: merge the pack entries first, then pull.
- **Kits, 2026-10-23** (branch `assets/kits-1024`; the user: the 11 community kits at 1024 px, the hewn walls and
  the Moria gate piece): the ten Meshy community kits of 2026-10-06/07 re-installed by `tools/meshy_kit/install.py`
  from their stamped downloads with `"texture": 1024`; 212 pieces went from 512 to 1024 px, 163 keep their size
  because their crop of the download's atlas holds no more (145 at 512, 17 at 256, one at 128). The tree-2k kit was
  at 1024 already. Graven_Throne (a remesh left flat) got weld, angle 40, height 1.0. The two hewn wall slabs stay
  flat: `--smooth --angle 30` on slabs of 100 and 67 triangles, hard corners on purpose. Store 49025492 (props,
  texture_variants; props keeps Timber_Outlook from 7fed9b32). Sheets, compare.txt and gate logs:
  `storage/kits-1024-2026-10-23/` on the desktop.
- **install.py, found on the way:** a whole re-install rewrites the kinds' blocks of `data/props/rules.json` and
  drops hand edits made there later (a kind's `height`/`widest`, merged comments); this run kept rules.json and
  imported_pieces.json as they were, since the pieces measure the same. A re-install of a kit should do the same,
  or `install.py` should leave a kind's hand fields alone.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
