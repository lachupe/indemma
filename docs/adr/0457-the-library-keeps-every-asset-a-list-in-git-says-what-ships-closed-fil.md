# 0457 — The library keeps every asset; a list in git says what ships; closed files never go public
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-11-29 and 2026-11-30)
Tags: store, release, tooling, models, assets   Tickets: FEAT.418, FEAT.440, FEAT.424, FEAT.425

Note: Accepted (merges five accepted decisions; no new rule); the public repositories are a plan, built in steps.

## Evidence
2026-11-30:
- "the store should be physically split AND flagged. so that things that are not in the release store, do not show up while
  testing."; in use: "the game has a code path, which might need this texture, model, music or image."; pruning: "No, we will
  curate from time to time." (0193)
- "I want physical separation of release and non release assets, so that issues are noticed in testing." (0196)
- "Make sure we have a request, reservation and retiring options for assets." (0197)
- "Plan public repo"; the Arda inputs: "We can in theory just link to their data? And keep a copy in our private repo." (0198)

## Decision
**Library and release set**
1. The library is the store's packs (`packs/<pack>/`), everything imported or generated, with provenance; each version is named
   by its manifest in `data/store.json`. No tool removes a file from it, there is no automatic pruning, and the user
   curates. It stays private and is the store tools' source of truth. (from 0193, 0196, 0198)
2. The release set is `data/release/<pack>.txt` in git: one file a line, relative to the pack's folder, per FILE, never per kit
   or pack. A used model ships with what it needs and nothing else of its kit. A listed file brings its `.import` and the
   README, licence and `.gdignore` of each folder above it. The world pack has no list: a release holds the whole bake. (from 0196)
3. **In use** means some code path of the game may need the file: reachable from a script, scene, catalogue or the baked
   world, rare paths included (time of day, season, weather, rare mobs). The census computes it. A run-time tour is a
   cross-check, not the rule. (from 0193)
4. The census's roots are the game, the bake's code (`bake/`) and the import scripts (`tools/import/`). Tests are not roots: a test of a
   library-only tool skips where its files are absent; a file only a regular test loads is reserved for that test. (from 0196)
5. A generated model (Meshy, Tripo) that nothing draws yet stays in the library's pool, never deleted; it ships only with
   `# reserved: PURPOSE` on its list line (0254, which ended 0196's "stay in the release even before anything draws them"). Third-party
   leftovers, developer data and unplayed music are library only, reversible per file. (from 0196)
6. A checkout is a release checkout by default: `tools/store.sh pull` puts only the release set in its pack folders and takes
   away the rest. `pull --library` (remembered per checkout) holds every file, for model makers and the census; `--release`
   turns it back. (from 0196)
7. The gate (`tools/asset_census.py check`, `tests/test_release_closure.py`) fails on a used file the release set lacks, a
   listed file the library lacks, and library files a release checkout still holds. (from 0196) A released file nothing reaches fails too,
   unless its line says `# reserved: PURPOSE`; a file on disk that no store version holds is only a note. (0254)
8. A push from a release checkout never shrinks the library: it sends the library's version with the checkout's files over
   it. (from 0196)

**One command** (from 0197): `tools/assets.py`, over the existing records, with no list of its own.
9. `find WORDS` first: reuse before asking. `request THING --for=PLACE --ticket=TICKET` with no match (or `--anyway`) writes
   the one row in `docs/model-requests.md`, the one wish list; never a second row for a thing. What is created or generated goes
   into `keep/` and `data/things/`.
10. `install CATALOGUE`: an item that names a use goes into the release set; a `none` item stays in the library. Other
    installers are followed by `add`, or by `asset_census.py check --add-missing`.
11. `add PATH` puts a library file in the release set. `retire PATH` takes one out; it stays in the library and `keep/`.
    `retire` is refused while the file is used or reserved.
12. `reserve PATH|FOLDER --for=PURPOSE` keeps files for a named use not yet drawn, as `# reserved: PURPOSE` on the list's line;
    `unreserve` drops it, `reserved` lists them. The troll kit (`assets/wallkits/troll`) is reserved for the warrens
    reshaping, FEAT.242.
13. `release` shows the release per pack against the library, by licence, and every file that may not be redistributed.

**Open and closed**
14. A file whose licence forbids redistribution (`redistribution_allowed: false` in `data/asset-provenance.json`) never goes into
    a public repository and reaches players only inside the built packs: EmacEArt, LowWorld, assets the user bought, the
    Kevin Iglesias clips, the Quaternius bestiary; Tripo and Hi3D output until checked; Freyja's paintings until she
    agrees. Open assets (CC0, CC BY, CC BY-SA) may live in a public one. (from 0193, 0198)
15. EmacEArt is the private store's `emaceart` pack, pulled like the others and kept out of git. `tools/install-town-pack.sh`
    only takes a new download in, followed by an import and `tools/store.sh push --only=emaceart`. The Low World kit stays
    behind `tools/install-lowworld.sh`. (from 0181)
16. Planned: `indemma-assets` (public: released files whose provenance allows it, at the same paths) and `indemma-closed`
    (private). Only the store tools write them, from the library and the release set. Generated models go public only once
    their service's terms are recorded. Without the closed files the game falls back; each fallback is checked before the
    switch. An `indemma-assets` past GitHub's guidance restarts its history at a new base. (from 0198)
17. The Arda inputs (ME-GIS, ME-DEM) stay in the private library (`arda/`); a public checkout fetches them from their
    authors (`arda/*/SOURCE.txt`). The world pack baked from them stays out of public repositories until the ME-GIS
    authors agree; the same question holds for the release packs. (from 0198)
18. Order: the licence pass, the store tools' extra targets, the size check against GitHub's limits, then the switch, timed
    with the public release. (from 0198)

## Why
A file the game needs but nobody listed is missing in every test checkout, so the next test names it. One list in git is
reviewable in a diff, and nothing ships against its licence.

## Consequences
- [0254](0254-a-model-made-for-a-mob-is-bound-to-it-exactly-nothing-unused-ships.md) binds a model made for a mob and holds "nothing unused ships".
- Raw sources and rejects live in `keep/` ([0024](archive/0024-raw-sources-in-keep.md)). A release's packs: ADR 0474.
- The licence pass is a precondition: about 1.4 GB of released files had no provenance row on 2026-11-30.

## Replaces
- 0181: carried in 14, 15. Dropped: the removed link-loop guard and repair script (done).
- 0193: points 1, 2, 3, 6 (1, 3, 14). Its second physical store is replaced by the list (0196). Points 4 and 5 are in
  ADR 0475. The skill names of its "Needed" list are dropped (built).
- 0196: carried in 1-8. Dropped: an unreached released file as a mere note, and undrawn generated models in the release (0254); the closed
  files' place, Q2 (0198); the first set's sizes; the migration of checkouts (done).
- 0197: carried in 9-13.
- 0198: carried in 1, 14, 16-18.

## Sources
ADRs 0181, 0193, 0196, 0197, 0198, 0254; docs/current/asset-stores.md; `tools/assets.py`, `tools/asset_census.py`, `tools/store.sh`.
