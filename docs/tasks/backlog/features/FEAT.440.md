---
id: "FEAT.440"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all landed tickets", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (releases, reports and data group)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.440 — Store split (library, release, closed), in-use census, one base plus one delta on R2, zstd, import/check/checkout/install skills (ADR 0193)
## Goal and scope

ADR 0193, the user's decisions of 2026-11-30. Today one store, and a release packs whole store folders (3.8 GB; props
1.42 GB and texture_variants 1.17 GB) with no check of use; a pack is versioned whole and nothing is compressed.

## Steps (one branch each)
1. Census tool: per store file, the code paths that may need it (scripts, scenes, catalogues, the baked world, rare
   paths included); a run-time tour as a cross-check; a report of the library's unused files with their sizes.
2. Store split:
   - the library (everything);
   - the release store (in use only), which play and test checkouts pull;
   - the closed store for files that must not be redistributed (licences in data/asset-provenance.json: EmacEArt,
     LowWorld, paid packs, Tripo/Hi3D until the user checks).
3. Skills: import (into the library, with provenance), check (is X in use, where), check out and check in (between
   library and release), install (what the launcher does).
4. Packer: release packs from the release store only; a delta pack = the files changed since the base (Godot loads it
   over the base); zstd per download; one base on GitHub Releases, one delta on R2, the old delta deleted.
5. Launcher install and update (FEAT.424) and CI products (FEAT.425) on top.

## Public assets repository (ADR 0198, the user 2026-11-30: "Plan public repo"), in order
6. **Licence pass** (before anything is published):
   - a provenance row, with `redistribution_allowed`, for every released file: today 1.4 GB have none (the texture tiers
     follow their source model's row; the creature bodies; `tools/assets.py release` counts them, aim 0);
   - the Meshy and Tripo terms for publishing generations recorded in their rows (paid-plan output; community CC0 models);
     Hi3D the same;
   - the open items of the audit: the Tennessippi treant's licence, OpenMoji's attribution, the Quaternius bestiary's terms;
   - the fallbacks without the closed files checked in a checkout that lacks them: EmacEArt (dressed stone), the Quaternius
     bestiary, the Kevin Iglesias clips.
7. **Store tools, extra targets**: `tools/store.sh push` sends the open part of the release set to indemma-assets and the
   closed part to indemma-closed, from the library and `data/release/`, in one command; `pull` takes a contributor's checkout
   from them (the closed part only with access); a test that no closed file can reach the public target.
8. **Size check**: the open release against GitHub's guidance (1 to 5 GB a repository, files under 100 MB) with the
   history a month of installs adds; if it does not fit, restart indemma-assets' history at each base (ADR 0193).
   - the Arda inputs: by link (the user, 2026-11-30: "just link to their data ... and keep a copy in our private repo");
     the derived world pack needs the ME-GIS authors' word before public repositories or public release packs carry it
     (a short request to them; ME-DEM's own source is uncertain too).
   Timing (agreed with the Release session, 2026-11-30): the game repository goes public on the Release runbook without
   waiting for indemma-assets (players get packs only through the launcher); indemma-assets follows the licence pass. The
   store.sh targets are in place before the runbook day, and any new repository URL goes to the Release session for the
   name map of tools/rename_repos.py. No public release carries the world pack until ME-GIS answers; closed files travel
   only inside packed .pck files (ADR 0181).
9. **Switch**, timed with the Release session's runbook (fresh public repositories, renames): create indemma-assets and
   indemma-closed, first push from the library, the contributor docs, the world pack still private until ME-GIS answers.

## Acceptance

- A play or test checkout has no file outside the release store.
- A release holds only in-use files, and adding one model makes a delta of about that model's size.

## Validation

The census report reviewed by the user before any file leaves the release set; packs.py check; a release start.

## Decisions and evidence

- ADR 0193. R2: $0.015 per GB-month, the first 10 GB free, egress free (Cloudflare price page, 2026-10-30).
- Step 1, the census (tools/asset_census.py, 2026-11-30, asset list b070f4bae): 3679 MB in 15 packs; used 2930 MB with sidecars and licences; 749 MB would leave a used-only release: unreferenced 646 MB (props 240, zones 138 = the 43 area mp3s, no code plays music; nature 53, animations 46 = the animation lab's packs, wallkits 39, creatures_stock 34, items 32) and listed-only 103 MB (creature bodies and their tier copies only the Mob panel F7 / creature gallery can choose). Report in <storage>/tmp/asset-census/; the user reviews it before any file leaves the release set.
- Licences, the user 2026-11-30:
  - The Universal Animation Library Pro is CC0-1.0: the License.txt in the bought zip says so (keep/quaternius/ual1-pro,
    also ual2-source). It may go in the public release.
  - Freyja's area paintings and music ship in the public release: she could not be reached, and the user takes the risk
    that she disagrees. The user asks the main MMapper maintainers. If she objects, the zones pack is taken out.
  - The game repository goes public in about one or two weeks (last pushes, then the first alpha testers).

- Step 2 (2026-11-30, Asset reshaping session, ADR 0196): the release set `data/release/<pack>.txt`, per file (the user:
  "the kits, do we have to deploy them fully even if we just use one model?": no), seeded from the census's used and
  listed-only files, the item icon pack and the user's own generated models nothing draws yet (the Release review's
  group 1, 278 MB; the troll kit reserved for the warrens reshaping, FEAT.242): 3,372 of 3,702 MB. The user's answers ("All 3 are good"): Q1 the committed lists, Q2 closed packs flagged in the private library,
  Q3 third-party leftovers, developer data and the area music library only, reversible per file; the user's own
  generated models stay in the release.
  Release checkouts by default; `pull --library` for model makers; `tools/asset_census.py check` in the gate. The census
  now reads `bake/` and `tools/import/` as code (a model the bake or the import script reads is in use: the treant textures).
  The packer reads `store_check.release_set_files()` (agreed with the Release session).
- Ownership (agreed with the Release session 2026-11-30): Asset reshaping owns tools/store*, store_check.py, data/store.json,
  indemma-store, asset_census.py, data/release/ and tools/release/packs.json; Release owns tools/release/* and asks first.
  The launcher (FEAT.424) waits for the split.
- Pre-public audit (2026-11-30, `<storage>/tmp/public-audit.md`): no closed-licence asset was ever committed to Indemma's
  history; nothing of the split needs a history rewrite. Before the packs go public: the Tennessippi treant's licence is
  unrecorded; OpenMoji (CC BY-SA) needs its attribution shown; the Quaternius bestiary's licence is custom; Kevin Iglesias
  clips ship only inside packs. `tools/assets.py release` shows 1,426 MB of released files under no provenance row
  (texture tiers, creature bodies): rows needed before going public.
- Pre-public audit, update (2026-11-30): the public repositories get fresh history and new names (indemma-main,
  indemma-store, ...), so the split lands in the new store repositories rather than rewriting indemma-store. Closed list kept
  as NOTICE.md: EmacEArt, Kevin Iglesias, the Quaternius bestiary (`redistribution_allowed: false`, set 2026-11-30 for the
  last two). ME-GIS (no licence) and ME-DEM (uncertain source) feed the world pack: the user asks the ME-GIS authors first.
- Later, one at a time to the user (the coordinator asks): `~/mume/assets` (legacy; three tools still default to it:
  install-town-pack.sh, fetch_openmoji.sh, blender/normalise_weapon.py; its copy is in keep/asset-library);
  `~/mume/generated_images` (295 MB, read by nothing) into keep/; the store's `bake-inputs/` and `packs/mumedb`.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: step 1, tools/asset_census.py (build, why, unused) and tests/test_asset_census.py; the inventory and target page docs/current/asset-stores.md (2026-11-30, Asset reshaping session)
Validation: none
Next action: land step 2 (ADR 0196) and step 3 (tools/assets.py, ADR 0197); then the user's Q1-Q3; then the release-store layout and manifest to the Release session for FEAT.424
Blockers / unverified: none

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/feat440-state copied 2026-12-16; branch deleted. The Handoff above (2026-11-30) is older than this state of 2026-12-02; the "Validation" numbers (census red) are from that day and must be re-checked on main before they are trusted.

- Landed (2026-11-30, SHAs of the archived lachupe/mume3d history): steps 1 to 3 as 08a12e8a1 (the coordinator first added 8 elven house files to the release lists, b5858ebb3): the census in the gate, release checkouts by default (`tools/store.sh pull --library` for model makers), `tools/assets.py` (find, request, install, add, reserve, retire, release; ADR 0197), the troll kit reserved for the warrens reshaping. Step 4's first part too: the packer reads the release set (`store_check.release_set_files()`); the base/delta packs and zstd stay with the Release session.
- Fix after the landing (2026-12-01): six Kenney kit textures (`assets/nature/<kit>/Textures/colormap.png`, 80 models) were missing from the release, as the census followed a model's textures only in its own folder; the user's play run on arch logged "Resource file not found". Added back, and the census now follows a model's images[].uri (`model_image_uris()`, tests ModelImages). Verified on arch: the six present, the next game log has none of the errors.
- After the landing (2026-12-01, the laptop baker session for this track, L-1201g; SHAs of the old history): the release-checkout leftover rule (a pull takes away or parks library files the release set does not hold; package s1201a had failed on 390 of them), bd07eab99; the asset-split review's fixes (findings 1, 2, 4: the census and .import, a stale asset list, a half-pulled library pruning on push; and the small findings), 09252ad6f.
- Going public postponed by the user (2026-12-01 ~11:45): "Clean up the tickets, orga and assets mess first". The coordinator's GO for steps 6 to 8 that night was followed by a hold until the user answers the Fable review's decisions (storage/reviews/fable-gsd-2026-12-01.md). Measured 2026-12-02: `tools/assets.py release` shows 1,448 MB released with no provenance row; store.sh has no public or closed target yet.
- ME-DEM is the only heightmap (the bake's `arda_dem()`); ME-GIS gives vector layers only (coast, rivers, lakes, forest, marsh, roads), no heights. Letters drafted for the user (2026-11-30): a GitHub issue on andrewheiss/ME-GIS and one on bburns/Arda (the 10k and 32k DEM's licence; the makers monks, Redrobes, jvangeld); no email addresses are in our copies. The user sends them. The 32k DEM POC is FEAT.443.
- State of 2026-12-02: steps 1 to 3 landed; main f763d4f84 census check RED, 44 problems (43 meshy-rustic *_Image_1.jpg flagged as used only by the stem_* name rule, and 272 local leftovers). Next action then: make the census check green (release the rustic Image_1 files, or narrow the stem_* rule), then step 6, the licence pass (1,448 MB without a provenance row), when the user lifts the hold on going public (ADR 0198). Blocker: the user's go for steps 6 to 9 and the ME-GIS/ME-DEM permissions for any public world pack.

## Closed by the user, 2026-12-25

> Close all landed tickets

Source: in chat to Orga Small, 2026-12-25 (releases, reports and data group). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
