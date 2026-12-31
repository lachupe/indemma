---
id: "FIX.2397"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Repository size review"
worker_size: "large"
verification: {"scenario": "A push leaves out a picture only when a .glb of the same pack holds the same bytes, and a pull into an empty checkout gives every pack file with the sha256 it had before", "measurement": "The new repository's reachable size by storage/store-size/measure.py, against 7414 MB on 2026-12-30"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_check tests.test_store_pack_push tests.test_store_upload"
deep_check: "Pull into an empty checkout from a trial store without the duplicate pictures and compare every pack file's sha256 with a checkout pulled today"
review: {"reviewer": "indemma-reviewer (fresh context)", "day": "2026-12-30", "sha": "d6f5ca18fb07", "verdict": "land", "check": ["test_store_inside.py"], "source": "<storage>/fix2397/review/findings.md", "topic": {}, "recorded_by": "afbcd126-1744-5fc6-b9a8-1d68f64c9df8"}
implementers: ["Repository size review", "Repository sizes", "afbcd126-1744-5fc6-b9a8-1d68f64c9df8", "mume-4d"]
stage: "handed-over"
branch: "fix/2397-store-duplicates@738ef9d5ac"
worktree: "mume3d-fix-2397"
stage_note: "Step 1 only, for tonight's bake; the ticket stays open for steps 2 to 4"
assignment: {"session": "afbcd126-1744-5fc6-b9a8-1d68f64c9df8", "name": "Repository size review", "machine": "archalpha", "worktree": "mume3d-fix-2397", "branch": "fix/2397-store-duplicates@738ef9d5ac", "started": "2026-12-30T16:15:36Z"}
---

# FIX.2397 — The store repository is 7.4 GB and growing: stop storing pictures twice, start a fresh repository, guard its size

## Goal and scope

Request, the user:
- 2026-12-29: "we just found out mume3d-store is too big. Check our repos for size, what they store and propose solutions."
- 2026-12-29, on the pictures stored twice: "Why do we do that?"
- 2026-12-30: "Add a ticket, write a handover, i will pass this to another istance"

Outcome: `indemma-store` well under GitHub's strong recommendation of 5 GB, no asset version lost, every checkout with the same
files as before, and a push that says so before the store grows too large again.

**Approved in general:** the user, 2026-12-30: "I guess we should go with your general plan too", in answer to handing step 1 over for the next bake that
runs anyway, after the report with the switch plan below. Read as: land step 1, and follow the switch plan. Still asked before it is done, because
nothing of it was named: the new repository's name, and the moment to create it, pause the pushes and archive the old one.

Constraints: ADR 0457 (the library keeps every asset, no tool removes one, the user curates), ADR 0474 (release packs).
The baked world stays on the branches `world` and `world-prev` until FEAT.915 (release files, agreed by the user 2026-12-30) is built.

## Measured 2026-12-30

`python3 -I ~/mume/storage/store-size/measure.py ~/mume/mume3d-store` (read-only, 25 s; report-2026-12-30.txt beside it):

| Part | MB |
|---|---|
| main, current files | 4860 |
| of these, pictures byte-identical to one inside a `.glb` (3670 blobs: texture_variants 704, props 626, creatures 142, wallkits 83, others 14) | 1570 |
| main, superseded versions (texture_variants 681, mountain 215, creatures 134, props 116, others 307) | 1453 |
| of these, the same duplicate pictures | 260 |
| world and world-prev together | 1101 |
| **all reachable** | **7414** |
| fresh repository, today's content | 5961 |
| fresh repository without the duplicates | **4391** |

- GitHub: under 5 GB strongly recommended, 10 GB listed as the repository limit, 2 GB a push, 100 MB a file.
- main gained 3.8 GB in the nine weeks to 2026-12-29, about 430 MB a week, and 338 MB (props) on 2026-12-29 alone.
- The earlier figures given to the user on 2026-12-29 (6.5 GB, fresh 3.7 GB) are out of date: props grew, and the two kept bakes no
  longer share files.
- Medium and High character bodies repeat the Low body's geometry: about 560 MB (measured 2026-12-29, before compression).
- About 640 MB of the library is in no release list. The user decided the library keeps it; not part of this.

## Cause

Nobody chose to store the pictures twice; no record gives a reason. Godot unpacks a `.glb`'s textures beside it (`embedded_image_handling=1`),
each with an `.import` that holds our compression settings and the uid. The unpacked pictures are needed in every CHECKOUT (the
settings, `tools/texture_imports.py`; `full_textures.gd` and `wall_surfaces.gd` read them by path). The store copies whole
folders, so it holds a second copy it does not need.

## Checked and tried 2026-12-30 (session "Repository sizes")

Step 1 is built on `fix/2397-store-duplicates`. Scripts and logs: `<storage>/fix2397/`. Everything ran against local bare copies of the real
store; nothing went to GitHub.

**The ticket's facts, checked**
- 1570 MB of duplicate pictures: right, all of them inside a `.glb` of the SAME pack (3836 files; 3833 beside their own `.glb`).
- Fresh repository: 4006 MB measured, not 4391. The difference is the two bakes, which pack from 1101 to 691 MB when packed together. Bakes
  pushed later will not pack like that, so count on about 4.4 GB after two more releases.
- Growth is not a steady 430 MB a week: 2610 MB came in from 2026-12-14 to 12-30, of which 718 MB duplicate pictures. At that pace
  a fresh repository passes 5 GB in one to two weeks, at the average of the ten weeks in about three.
  Of the 2610 MB, 826 MB are already superseded: 955 MB went into `texture_variants/characters` (412 superseded), 482 MB into the Havens kits.
- Medium and High bodies: 563 MB of repeated geometry is before compression. In git it is about 310 MB (285 of it in `texture_variants`).
- GitHub's pages: "less than 5 GB is strongly recommended" (about large files), 10 GB is the recommended maximum (repository limits), 2 GB a push and 100 MB
  a file are enforced. Release assets: under 2 GiB a file, no limit on the total size or bandwidth.
- GitHub's API gives 6.55 GB for the repository today.
- The bundle of 2026-10-29 is not in `keep/archive/` (which is a link to the external drive), nor in the archive folders looked at there.
- Not on the ticket's list of readers: `tools/release/macapp/app_data.py` reads the store's git directly. It would have left pictures out
  without a word (its three packs hold none today). Repaired on the branch. The other listed readers read manifests or the checkout only.

**The untested ideas**
- The index beside the manifest (`packs/<pack>.inside.json`): works, the manifests' sha256 do not change.
- The archive ref: works (`refs/archive/main`, found by `git log --all`). A clone that has the old history needs only the ref; a new clone
  would fetch 6.4 GB for it, so do not make every clone take it.
- Better for main: a fresh repository made from the newest store content ALONE breaks `pull` on today's main, because main names the `props`
  before FEAT.851 (pushed, not landed). Two first commits (the versions main names, then the newest) cure it at no cost in size: tried, a new
  clone pulls main's own record. 6 of 139 worktrees name a version that is neither; only they need the archive ref.

**Results on the real store's content**
- Library checkout: 24504 files, every sha256 the same as a pull by today's tool from today's store. Release checkout: 19635 files, the same.
- Pull time 243 s against 259 s. A push of two changed props from a release checkout: 1.3 MB, the picture that differs by one byte stored.
- Today's tool still pulls from a store whose duplicates were taken out, as long as the old history is there (0.3 s more a picture). From a
  fresh repository it cannot rebuild them: every branch must have the new tool before it pulls from there.

- Repeated with the reviewed code on a fresh one-commit store plus the archive ref: main's record 23538 files, release tag v0.4.0 23243 files
  (without its baked world, which the store no longer has), 0 missing or wrong.
- The independent review found eight faults in three rounds (`<storage>/fix2397/review/findings.md`), all repaired with tests. The worst: a library
  checkout that lacked a left-out picture could push and drop it from the library without `--prune`.

## Switch to the new repository (plan of 2026-12-30, agreed in general by the user; name and moment still to ask)

1. Step 1 lands first, on the old repository. It costs nothing there (the pictures are in its history) and stops new duplicates.
2. Open branches merge main, so that they have the new tool. An older tool finds a left-out picture only where the old history is on disk (the archive ref),
   not in a new clone, and an old
   tool in a library checkout whose pull failed can drop pictures by a push.
3. The user says when: no package, no bake, no model push. Store pushes pause for about an hour.
4. Take the duplicates out of the newest content, make two commits (the pack versions main names, then the newest), push in parts under 2 GB with
   `world` and `world-prev`. Measure, and pull into an empty checkout from it before anyone switches.
5. Names: the new repository is `indemma-release-kit`, private (the user, 2026-12-30: "Repo.. call it indemma-release-kit?"; free on GitHub that day); the old one keeps `indemma-store` and is archived where it is (read-only, private). A forgotten clone can
   then still pull and its push is refused by GitHub. Not the other way round: if the new one took the old name, a push from a forgotten clone would
   rebase its 264 commits onto the new history (`send()`; read in the code, not tried). To change: `REPO_URL`, docs, `tools/rename_repos.py`. The local
   folder keeps its name, so no path changes.
6. Each clone (arch, laptop, rented machine) is switched by hand: keep the old main as `refs/archive/main` where the old history is already on disk
   (arch, laptop), a plain new clone elsewhere. A pre-commit hook in each store clone refuses a picture that an index already names, whatever the tool's age.
7. `data/store.json` is recorded again (`commit`, the world's `commit`) and lands.
Way back: until step 7 lands, un-archive the old repository and point the clones at it again.

Size after it: 4.0 GB, about 4.4 GB after two more bakes. What keeps it under 5 GB, by effect:
- The bakes as release files of the private repository instead of branches: agreed by the user, 2026-12-30, FEAT.915. About 0.7 GB less at the start,
  1.1 GB after two more bakes.
- Step 4, bodies built on pull: about 0.3 GB, not 0.56.
- Fewer pushes of unfinished models: 826 MB of the last 2610 MB were replaced within days.
- Without any of these the new repository passes 5 GB in one to three weeks. 10 GB is GitHub's recommended maximum, not a block.

## Plan (proposals, not decisions)

1. **Push leaves the duplicates out, pull writes them back.** In `tools/store_check.py`:
   - `send_pack()` skips a picture when a `.glb` of the same pack holds exactly the same bytes. Anything else is stored as today.
   - `pull_packs()` takes such a picture out of the `.glb`, and `put()`s it only when its sha256 is the recorded one.
   - Suggested: **leave the pack's manifest as it is** (`manifest_text()`, the picture still listed with sha256 and bytes) and put where
     to find it in a separate index beside it. The manifest's sha256 then stays the same, so `data/store.json` and other
     branches need no change. Not tried yet.
   - Keep every `.import` and `.uid`.
   - A `.glb` can come from the main checkout by hard link; the picture must work in that case, in a release checkout that lacks the `.glb`, and
     where `send_pack()` fetches a library-only file with `from_history()`.
   - Check the other readers: `store_upload.py`, `release_set.py`, `asset_census.py`, `assets.py`, `made_for.py`, `release/packer.py`,
     `store.sh provenance`.
2. **A fresh repository.** Deleting files does not shrink git history, so step 1 only pays off with this. New main from today's
   content in pushes under 2 GB each, plus `world` and `world-prev`. The old repository stays, private and archived (read-only).
   - 29 of 158 worktrees and 15 release tags (counted 2026-12-29) name older pack versions. `from_history()` searches `git log --all`, so
     fetching the old main into the clone as an extra ref should keep them readable. A new clone needs that ref too. Test it.
   - `update_from_remote()` only fast-forwards and `send()` rebases: a clone still on the old history, pointed at the new repository, will stop
     or try to replay 260 commits onto it. Every clone (arch, laptop, rented machine) is switched by hand.
   - `store_check.py` of an older branch would push the pictures again. Pause pushes, switch, and let no old branch push.
   - `data/store.json` names store commits (`commit`, the world's `commit`): record them again.
   - The names: `REPO_URL`, `bake/shared/paths.py store_repo()`, `tools/rename_repos.py`.
3. **Size guard in `store.sh push`**: tell the reachable size after a push, warn, and refuse above a limit unless overridden. The fresh repository
   starts at 4.4 GB, so a warning at 4 GB would sound at once: choose the numbers after step 2, or do step 4 first.
4. **Later: build the Medium and High bodies on pull** from the Low body's geometry (about 560 MB less). `character_tiers.py`
   already checks that only the pictures differ.

At 430 MB a week, less the share of duplicates, the fresh repository passes 5 GB again within weeks without step 4 or fewer model
revisions. Tell the user this with the plan. History was already cut once, on 2026-10-29 (store commit 71d10d59). That commit names
a bundle in `keep/archive/mume3d-store/`; it was not there on 2026-12-30. Ask the user where it is; do not count on it.

## Found beside it, not part of this ticket

- `data/world/edges.json.gz` in the game repository grows by 5 MB with every release bake: BAKE.244 (split off by the user, 2026-12-30).
- Local on arch: 1.6 GB of unreachable objects in the store clone, 1.5 GB in `mume3d/.git/rr-cache`, 61 GB in `storage/` (2026-12-29).

## Acceptance

- The new repository's reachable size is measured and told to the user beside 7414 MB; nothing the old one held is lost.
- A pull into an empty checkout gives, for every pack, the same files and sha256 as a pull before the change. Release and library checkouts both.
- A picture that differs from the one in its `.glb` by one byte is stored and comes back unchanged.
- A branch and a release tag naming an older pack version can still be pulled.
- A pull that cannot rebuild a picture names it and fails; it never leaves the file missing without a word.
- No bake is needed: the bake's inputs have the same bytes. Show it, do not assume it.

## Validation

`tests/test_store_check.py`, `tests/test_store_pack_push.py`, `tests/test_store_upload.py`, with new cases for each acceptance line. Then
a trial against a local bare repository made from the real store, before anything reaches GitHub.

## Handoff / resume

Updated: 2026-12-30
Commit: fix/2397-store-duplicates @ d6f5ca18fb (step 1 only; the ticket stays open for steps 2 to 4)
Validation: independent review "land" for that commit; `tools/quick_gate.sh --landing` PASSED on it, 18 Python modules, no Godot test selected
(`<storage>/fix2397/logs/gate.log`); handover_check ok. Not sent to the coordinator yet.
Landing: `tools/landing_kind.py` says "needs bake", only because `bake/recipe.py` names `tools/store_check.py` as code of step 10 (the verify and its stamp).
Nothing the bake writes changes. Never start a bake for it: it rides with the next one that runs anyway.
Step 1 is on main since 2026-12-30 (package bake1230e, 738ef9d5ac). First real push under it: props, store commit 182003aa (MAPEDIT.1814, another session):
5616 files in the manifest, 4073 stored, 1543 (641 MB) only inside their .glb; each of them cut out and its sha256 right, none missing, none lost from
the manifest (`<storage>/fix2397/check_push.py`).
Next action: FEAT.915 (bakes as release files) lands with the next bake that runs anyway; then ask the user for the hour of the switch and tell the landing
session: no package, bake or landing may run in it.
Blockers / unverified: the hour of the switch; the bundle of 2026-10-29 counts as lost. The user, 2026-12-30: "Either gone or in the
WD backup". Looked for by name on the WD drive (the project's backup folder: `keep/`, its archive, the cleanup, removed-checkout and release folders, the
packed home data; the drive's top folders two or three levels deep) and in the store clone: not found, and the clone has no commit older than the cut. Not every
folder of the drive was searched. So store history before 2026-10-29 is gone as far as known; the old GitHub repository holds everything since: archive it,
never delete it. `test_store_upload` failed once in
21 runs on a loaded machine, cause not found.

## Independent review 2026-12-30 · d6f5ca18fb07 · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- day: 2026-12-30
- sha: d6f5ca18fb07
- verdict: land
- check: test_store_inside.py
- source: <storage>/fix2397/review/findings.md
- recorded_by: afbcd126-1744-5fc6-b9a8-1d68f64c9df8
