---
status: current
checked: 2026-11-30
---
# Asset stores: where assets live, and the library / release split

Every place Indemma's assets live today, who writes and reads each, and the target layout of
[ADR 0457](../adr/0457-the-library-keeps-every-asset-a-list-in-git-says-what-ships-closed-fil.md) (FEAT.440). The user,
2026-11-30: "we need to finish the asset reshaping, to be able to allocate, create, generate, find, install, retire, and
actually find out what is in the release for assets. I want physical separation of release and non release assets, so
that issues are noticed in testing."

Measured on arch, 2026-11-30 (`du -sh`; the store packs from `data/store.json`; use from `tools/asset_census.py`).

## Today

| Place | Size | What | Written by | Read by |
|---|---|---|---|---|
| `indemma-release-kit` (private GitHub repo, cloned beside the checkout as `indemma-store`; `bake/shared/paths.py store_repo()`; its history starts on 2027-01-02, the older one is in the archived repository `indemma-store`) | 7.8 GB clone: `packs/` 3.6 GB, history 3.7 GB, `maps/` 104 MB, `arda/` 46 MB, `bake-inputs/` 44 MB; each baked world as a file on the draft release `baked-worlds` | 16 asset packs with a manifest each (`packs/<pack>.json`), the map exports, the Arda bake inputs | `tools/store.sh push` | `tools/store.sh pull`, the bake (`arda`, the map), `tools/release/` |
| Checkout `assets/<pack>/`, `data/world` | 3.6 GB | the packs as `data/store.json` names them, gitignored; worktrees hard-link big files to the main checkout's | `tools/store.sh pull`; installers write new files here first (`tools/meshy_kit/install.py`, `tools/images/tripo_install.py`, `tools/player_bodies.py`, `tools/meshy/texture_variants.py`, `tools/bake_animation_packs.gd`, `tools/install-town-pack.sh`) | the game, the bake, the tests, `tools/asset_census.py`, `tools/asset_list.py`, the release packer |
| Checkout `assets/` in git | about 22 MB | `ui` (840 files), `cavekit`, `dungeonkit`, floors, `doors`, `weather`, `boot`; READMEs and scripts of `ground` and `mountain` | hand, `tools/avatar_write_metadata.py`, `tools/build_social_icons.py`, `tools/make_boot_splash.py`, `tools/hud_theme_bake.gd`, `tools/small_pictures.py` | the game |
| `keep/` (arch only, backed up by hand, never deleted) | 31 GB | sources: `meshy/` 12 GB (854 jobs), `tripo-studio/` 3.8 GB, `tripo/` 0.9 GB, `images/` 1.3 GB (the picture library), `image-batches/` (picture inboxes), `animation-packs/`, `downloads/` (raw CC0 downloads), `asset-library/` 3.9 GB (the first machine's vendor zips and kits), run results, archives | `tools/meshy/meshy.py`, `tools/tripo/tripo.py`, `tools/images/img.py`, `bulk_images.py`, `tripo_sort.py`, `tools/player_bodies.py`, the user | the installers above, `tools/meshy/prompt.py`, `stamp_sources.py`, `texture_variants.py`, `character_tiers.py` |
| `~/mume/assets` (legacy, 2026-09-29) | 2.0 GB | the first machine's library: vendor packs, the EmacEArt download, ambientCG downloads, the first map | nobody since 11-15 | still the default of `tools/install-town-pack.sh`, `tools/fetch_openmoji.sh`, `tools/blender/normalise_weapon.py`; `docs/setup.md` tells a new machine to unpack it. A copy is in `keep/asset-library` |
| `~/mume/manual-downloads` | 96 MB | map exports and body zips the user downloads | the user | `bake/shared/paths.py downloads()`: `tools/player_bodies.py`, `tools/images/tripo_sort.py`, the map intake |
| `~/mume/generated_images` | 295 MB | 143 `exec-<uuid>.png` pictures, newest 2026-11-30 | an image tool outside the repos | nothing in the repos |
| `storage/` | scratch | `storage/meshy` (an older Meshy folder), `store-kept/` (what a pull replaced), `asset-list/` | tools | tools; deletable |
| indemma-knowledge | 200 MB | picture prompts (`generations/image-batches/`), studies | the model maker | the model maker |

Records in Indemma's git: `data/store.json` (the store commit and each pack's manifest sha256), `data/asset-provenance.json`
(licence and files per pack), `data/props/imported_pieces.json` and `data/props/meshy_kits/*.json` (installed pieces and
their sources in `keep/`), `data/things/` (one thing's briefs, prompts, pictures, jobs, models), `data/images/library.json`
(the picture library's index), `docs/model-requests.md` (the one wish list).

**What is wrong today.** Every checkout pulls every pack whole, so a file the game uses but nobody listed works on every
machine and fails nowhere; 749 MB of the 3.7 GB nothing in the game reaches (census, 2026-11-30). A release packs whole
store folders. Finding whether a model exists means reading five lists. Nothing reports what a release holds.

## Target

| Store | What | Where | Who sees it |
|---|---|---|---|
| **Library** | everything imported or generated, with provenance; never pruned by a tool (the user curates) | `indemma-release-kit` `packs/` as today; a pack's manifest is the library's version of it | model makers (a library checkout), the census |
| **Release** | only files some code path of the game may need | the **release set**, `data/release/<pack>.txt` in Indemma's git: one file per line, relative to the pack's folder; a source's `.import`, and the README and licence of a folder that has a listed file, go with it | every play and test checkout (they hold nothing else), the release packer |
| **Closed** | files whose licence forbids redistributing them (EmacEArt; bought packs) | in the private library, flagged in `data/asset-provenance.json`; they ship only inside our built packs, never as files in a public repo | as library and release |
| **Sources** | raw jobs, pictures, downloads, bought zips | `keep/` as today | model makers |

A checkout is a **release checkout** (the default) or a **library checkout** (`tools/store.sh pull --library`, remembered
per checkout; model makers and the census). In a release checkout `tools/store.sh pull` puts only the release set in
`assets/` and takes away any other pack file that the library holds unchanged; so a file the game needs but nobody put in
the release is missing in every test, and the check names it:

- `tools/asset_census.py check` (in the quick gate when code, data or the release set change): every file the census finds
  used is in the release set (else it fails, naming the file and the chain that reaches it); every release-set file is in
  the library; a release checkout holds no pack file outside the release set. A release file nothing uses any more is a
  note (a retire candidate), not a failure.
- `tools/store.sh push` from a release checkout sends what it has and never removes a library file it lacks.

One asset lifecycle, one command, `tools/assets.py`, over the records that exist (no second list):

| Step | Command | Record |
|---|---|---|
| allocate (request) | `assets.py request THING --for --ticket` (skill indemma-request-model): find first, then one row | a row in `docs/model-requests.md` |
| create, generate | `tools/meshy/meshy.py`, `tools/tripo/tripo.py`, the picture batches | `keep/`, `data/things/` |
| find (reuse first) | `assets.py find WORDS` | pieces, things, the census, the release set, `keep/meshy` |
| install | `assets.py install` (the installers above) | the library pack, provenance, the catalogue, and the release set when the model names a use |
| reserve | `assets.py reserve PATH\|FOLDER --for PURPOSE`, `unreserve`, `reserved` | the release-set line, `# reserved: PURPOSE` (the troll kit: the warrens reshaping, FEAT.242) |
| retire | `assets.py retire PATH` (refused while used or reserved) | out of the release set; stays in the library and `keep/` |
| what is in the release | `assets.py release` | per pack: files, MB, licences, closed files |

## Public assets (ADR 0198, planned)

The open part of the release goes to a public repository, indemma-assets; the closed files to a private one, indemma-closed;
the library stays private. The mechanism above is unchanged. Order: the licence pass, the store tools' extra targets, a size
check, then the switch with the public release (FEAT.440 steps 6 to 9).

## Steps (FEAT.440)

1. This page; the census (done, 07f7ac203).
2. The release set and the release checkout: `data/release/`, `pull --library`, the check in the gate (ADR 0196, built
   2026-11-30: `tools/release_set.py`, `tools/asset_census.py check`, `tests/test_release_closure.py`).
3. `tools/assets.py` over the existing tools (ADR 0197, built 2026-11-30).
4. The ADR of the physical split and the lifecycle, in the landing of 2 and 3.

## Before the release goes public

From the pre-public audit (2026-11-30): no closed-licence asset was ever committed to Indemma. Still to record in
`data/asset-provenance.json` before release packs are public: the Tennessippi treant's licence; OpenMoji's attribution
(CC BY-SA); the Quaternius bestiary's custom terms; and rows for the released files no row covers yet (texture tiers,
creature bodies: `tools/assets.py release` counts them).

Closed (shipped only inside our packs, `redistribution_allowed: false`, as NOTICE.md on the public-release branch lists
them): EmacEArt, the Kevin Iglesias clips, the Quaternius bestiary. `tools/assets.py release` names their files.

The Arda inputs (the store's `arda/`: ME-GIS shapefiles, no licence, the authors ask for permission; ME-DEM, its source
data uncertain) feed the world pack's heights and land: not clearly safe to publish until the user has asked the ME-GIS
authors (pre-public audit, 2026-11-30). Status 2026-12-01: the permissions (the ME-GIS authors, and MUME for its texts) are requested and in process; the user: "2 permissions are in process. act for now as if we have one." Planning treats them as granted; nothing is published before they arrive. The public repositories start with fresh history under new names (indemma-main,
indemma-store, ...): the library and release stores land there rather than rewriting indemma-store.

## Decided, and still open (the user)

- Decided 2026-11-30 (the user, "All 3 are good"; ADR 0196): the committed release lists (Q1); closed packs flagged in
  the private library (Q2); third-party leftovers, developer data and the area music library only, reversible per file
  (Q3); the user's own generated models stay in the release. The release is per file: one used model of a third-party
  kit ships without the rest of the kit.
- Later, one at a time: `~/mume/assets` (the three scripts point at `keep/asset-library` and `keep/downloads`, then the
  folder may go, its copy is in `keep/`); `generated_images` into `keep/`; the store's `bake-inputs/` and `packs/mumedb`.
