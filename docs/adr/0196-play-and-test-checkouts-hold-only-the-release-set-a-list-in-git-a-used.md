# 0196 — Play and test checkouts hold only the release set, a list in git; a used file missing from it fails the gate
Status: accepted; where the release and closed files are kept (Q1, Q2) superseded by 0198, the mechanism stands
Date: 2026-11-30   Decided by: the user (physical separation; Q1, Q2 and Q3 below, put to the user through the Laptop
Coordinator: "All 3 are good")
Tags: store, release, tooling   Tickets: FEAT.440

## The user's words
2026-11-30, to the Laptop Coordinator: "we need to finish the asset reshaping, to be able to allocate, create, generate,
find, install, retire, and actually find out what is in the release for assets. I want physical separation of release and
non release assets, so that issues are noticed in testing. This need to happen."
On the three questions (Q1 the committed lists rather than a second repository, Q2 closed packs flagged in the
private library, Q3 the unused groups library-only): "All 3 are good". And: "the kits, do we have to deploy them fully
even if we just use one model?"
Earlier the same day (ADR 0193): "the store should be physically split AND flagged. so that things that are not in the
release store, do not show up while testing."

## Context
Every checkout pulled every store pack whole (3.7 GB), so a file the game used but nobody had listed worked everywhere and
failed nowhere. The census (`tools/asset_census.py`, FEAT.440 step 1) found 646 MB that nothing reaches. A second
repository holding copies of the release files would add about 3 GB to GitHub and a second push to every install, and
would still need a check to say which files belong in it.

## Decision
1. **The library** is the store's packs (mume3d-store `packs/<pack>/`), each version named by its manifest in
   `data/store.json`, as before. No tool removes a file from it.
2. **The release set** is a list in mume3d's git, `data/release/<pack>.txt` (Q1): one file a line, relative to the
   pack's folder. It is per FILE, never per kit or pack: a used model ships with what it needs (the textures and scenes
   its file and import name, found by the census) and nothing else of its kit; the rest of a third-party kit stays
   library only. The models generated for this game (Meshy and Tripo, the user's own) stay in the release even before
   anything draws them, as the user confirmed with Q3. A listed file brings its `.import` and the README, licence and `.gdignore` of each folder above it. The world
   pack has no list: a release holds the whole bake (`tools/release_set.py`).
3. **A checkout is a release checkout by default.** `tools/store.sh pull` puts only the release set in its pack folders
   and takes away the library's other files. A library checkout (`tools/store.sh pull --library`, remembered per
   checkout) holds every file: model makers, the census. `--release` turns it back.
4. **The gate names a missing file.** `tools/asset_census.py check` (`tests/test_release_closure.py`, picked when code,
   scenes, the bake, data or assets change) fails on: a file the census finds used (a code path of the game or the bake may
   need it, ADR 0193) that the release set lacks; a listed file the library lacks; library files a release checkout still
   holds. A released file nothing reaches any more is a note (a retire candidate); the user curates.
5. **A push from a release checkout never shrinks the library**: it sends the library's version with this checkout's
   files over it.
6. The census counts the bake's code (`bake/`) and the import scripts (`tools/import/`) as roots beside the game's: a
   model the bake or an import reads is in use. Tests are not roots: a test of a library-only tool (the animation lab)
   skips where its files are absent; a file only a regular test loads is reserved for that test (ADR 0197).

## Why
A file the game needs but nobody put in the release is now missing in every play and test checkout, so the next test that
loads it fails, and the check says which file and which line of code needs it. One list in git keeps the release
reviewable in a diff, needs no second repository, and leaves the library whole.

## Consequences
- The first release set is the census's used and listed-only files (the creature bodies a hand choice can pick), the item
  icon pack its test counts, and the user's own generated models nothing draws yet (the Meshy props, wall kits and their
  low tiers: 278 MB, the troll kit reserved for the warrens reshaping): 3.4 GB of 3.7 GB. Q3 (the user): third-party
  leftovers (~120 MB), developer data (~75 MB) and the area music (138 MB) are library only for now, reversible per
  file; the music returns when code plays it.
- Existing checkouts become release checkouts at their next pull. A model maker runs `tools/store.sh pull --library` in
  its worktree first.
- The release packer (FEAT.423, FEAT.424) packs a release checkout, or reads `data/release/` (`tools/release_set.py list`).
- Closed packs stay in the private library, flagged closed in `data/asset-provenance.json` (`redistribution_allowed:
  false`) and shipped only inside built packs (Q2, the user); a separate closed repository is needed only if the library
  itself goes public.
- Refines ADR 0193 points 1 and 2 (how the two stores are kept apart).

## Sources
FEAT.440; docs/current/asset-stores.md; tools/release_set.py, tools/store_check.py, tools/asset_census.py; the census of
2026-11-30 (`<storage>/tmp/asset-census`).
