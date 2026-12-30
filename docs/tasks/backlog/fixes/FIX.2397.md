---
id: "FIX.2397"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Repository sizes"
worker_size: "large"
verification: {"scenario": "A push leaves out a picture only when a .glb of the same pack holds the same bytes, and a pull into an empty checkout gives every pack file with the sha256 it had before", "measurement": "The new repository's reachable size by storage/store-size/measure.py, against 7414 MB on 2026-12-30"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_check tests.test_store_pack_push tests.test_store_upload"
deep_check: "Pull into an empty checkout from a trial store without the duplicate pictures and compare every pack file's sha256 with a checkout pulled today"
implementers: ["Repository sizes", "afbcd126-1744-5fc6-b9a8-1d68f64c9df8"]
stage: "in-progress"
branch: "fix/2397-store-duplicates"
worktree: "mume3d-fix-2397"
stage_note: "Step 1 only: push leaves duplicate pictures out, pull writes them back. Tested against a local bare repository, never GitHub."
assignment: {"session": "afbcd126-1744-5fc6-b9a8-1d68f64c9df8", "name": "Repository sizes", "machine": "archalpha", "worktree": "mume3d-fix-2397", "branch": "fix/2397-store-duplicates", "started": "2026-12-30T11:25:04Z"}
---

# FIX.2397 — The store repository is 7.4 GB and growing: stop storing pictures twice, start a fresh repository, guard its size

## Goal and scope

Request, the user:
- 2026-12-29: "we just found out mume3d-store is too big. Check our repos for size, what they store and propose solutions."
- 2026-12-29, on the pictures stored twice: "Why do we do that?"
- 2026-12-30: "Add a ticket, write a handover, i will pass this to another istance"

Outcome: `indemma-store` well under GitHub's strong recommendation of 5 GB, no asset version lost, every checkout with the same
files as before, and a push that says so before the store grows too large again.

**Not approved yet:** the user has not answered whether to do this. Creating a repository, renaming or archiving the old one,
and pausing the store pushes each need the user's word first. Building and testing the tool change does not.

Constraints: ADR 0457 (the library keeps every asset, no tool removes one, the user curates), ADR 0474 (release packs).
The baked world stays on the branches `world` and `world-prev`, as now.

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

- `data/world/edges.json.gz` in the game repository: 299 MB of old versions, 83 commits in 30 days at 5 MB each. `gzip --rsyncable` cut
  12 versions from 52 to 19 MB in git, for a file 9% larger; plain JSON is 134 MB, over GitHub's file limit. Python's `gzip`
  (`bake/shared/gzip_io.py`) has no such option. It is bake code: only with a bake that runs anyway, in a ticket of its own.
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
Commit: none; nothing built, no branch. Only measured.
Next action: build and test step 1 in a worktree, against a local bare repository. Then ask the user about step 2.
Blockers / unverified: the user's word on the new repository and the pause; the index beside the manifest and the archive ref are
untested ideas.
