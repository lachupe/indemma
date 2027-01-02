# 0614 — Every landed bake is kept as a release file of its own
Status: accepted
Date: 2026-12-30   Decided by: the user
Tags: store, release, bake, tooling   Tickets: FEAT.915, FIX.2397

## Evidence
The user, 2026-12-30, on keeping the baked worlds as GitHub release files: "Agree to release files. This is a product. Why teo files two?
Each til3 new one right"; and on the rule for which files stay: "I guess we should go with your general plan too".

## Context
Since 2026-10-29 the baked world is one commit on the store's branch `world`, overwritten by each release, with the one before on
`world-prev`. The two add 1.1 GB to a repository GitHub wants under 5 GB, and an older bake is gone after two more: of the 16 release
tags on 2026-12-30, 3 still had theirs.

## Decision
- Each bake that lands becomes one file on the draft release `baked-worlds` of the store repository. No bake replaces another.
- The file is a git bundle of the commit `data/store.json` names, so a pull gets that same commit and every reader stays as it is.
- The bakes of published releases stay for good. Of the others stay those main or a branch names, and the newest five. Only
  `tools/store.sh world-files --prune --yes` removes a file; it removes nothing when a branch, a tag or a record cannot be read.
- Until the store moves to its new repository (FIX.2397) the branches `world` and `world-prev` are still written as well, so that a
  branch with the older tool can pull. The new repository gets no such branches.

## Why
A branch holds one bake, a product needs the world of each release it shipped. Release files do not count toward the repository's
size, and GitHub documents no limit on their total; one file may be 2 GiB, a bake is 0.53 GB.

## Consequences
- Replaces the decision of 2026-10-29 (recorded in `tools/store_check.py`, no ADR) once the branches go.
- The file is sent after the landing, in the background: pushing the same bake as a branch took 5 to 13 minutes in four landings, and a
  second upload (its time is not measured) would hold every other landing. The store clone holds a bake until its file is there. Once the
  branches go, the file has to be there before main names the bake, so that step moves into the landing.
- At most 1000 files fit on one release; at 156 bakes a month `--prune` has to run now and then.
- A machine that pulls an older bake needs `gh`, signed in.

## Amendment 2027-01-01
The branches `world` and `world-prev` stop before the store moves, not with it. The reason to write them on was a branch with the older tool.
Such a branch names a newer bake only after it merged main, and then it has the new tool. The file is sent while the landing's gate runs, and
main is pushed only when it is there. Measured that day: 72 to 123 s a bake (seven real uploads), against 5 to 13 minutes as a branch.
The record's world entry names the commit and no branch; the store's address is the record's `store`.

## Sources
FEAT.915 (measurements, plan), FIX.2397 (the store's size), FIX.791 and FIX.853 (why two bakes were kept).

Carried out 2027-01-02: the store is the private repository `indemma-release-kit`; `indemma-store` is archived with its history and is never deleted (FIX.2397).
