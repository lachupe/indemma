---
id: "FEAT.915"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Repository size review"
verification: {"scenario": "A pull into an empty checkout gives the baked world data/store.json names from its release file, every sha256 right, and a second push leaves the first file unchanged"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_check tests.test_store_upload tests.test_release_app_data"
deep_check: "An already baked world packed, pushed to a local stand-in and pulled into an empty checkout, sha256 compared"
stage: "in-progress"
branch: "feat/915-store-switch"
worktree: "mume3d-store-switch"
stage_note: "Last stage and the code for the switch: release files only, the address in the record, hooks, the switch tool"
assignment: {"session": "afbcd126-1744-5fc6-b9a8-1d68f64c9df8", "name": "Repository size review", "machine": "archalpha", "worktree": "mume3d-store-switch", "branch": "feat/915-store-switch", "started": "2027-01-01T11:57:18Z"}
implementers: ["Repository size review", "Repository sizes", "afbcd126-1744-5fc6-b9a8-1d68f64c9df8"]
review: {"reviewer": "indemma-reviewer (fresh context)", "day": "2027-01-01", "sha": "30d8b2185c3c", "verdict": "land", "check": ["test_store_switch.py", "test_store_upload.py"], "remaining": "the landing with a bake that runs anyway; three small leftovers in the hand-off", "source": "<storage>/fix2397/review915/findings-switch.md", "topic": {}, "recorded_by": "afbcd126-1744-5fc6-b9a8-1d68f64c9df8"}
---

# FEAT.915 — Keep every released baked world as a GitHub release file, not on the store branches world and world-prev
## Goal and scope

Request, the user, 2026-12-30, on the proposal in FIX.2397 to keep the baked worlds as GitHub release files instead of store branches: "Agree to
release files. This is a product. Why teo files two? Each til3 new one right" (typed on a phone; read as: why two files? each time a new
one, right?)
Outcome: every baked world that lands becomes a new file of its own on a GitHub release of the private store repository. No bake
overwrites another. The branches `world` and `world-prev` are no longer needed, and git no longer carries the baked worlds.
Depends on: none to build. Best switched together with the new store repository (FIX.2397, "Switch to the new repository").
Constraints: this replaces the user's decision of 2026-10-29 (the baked world on the branch `world`, one commit without parent): write an ADR with
the implementation. A checkout gets the same files with the same sha256 as today. The store and its releases stay private.

Fact and owner: `tools/facts.py who world` before building; the owner of publishing the world is `tools/store_check.py` today.

## Why two are kept today, and why that ends

A branch holds one bake, and the next push replaces it. A bake is pushed before its package lands. If that package never lands, main still needs the
bake before it, so that one moves to `world-prev` (FIX.791, FIX.853). As separate files nothing is replaced, so there is no "previous" one.

## Acceptance

- A push of a new bake adds one file named after its content; no earlier file changes.
- A pull into an empty checkout gives the baked world of the version `data/store.json` names, every file's sha256 as in its manifest. The same for a
  release tag whose bake is kept.
- A missing, cut-off or changed file is named and the pull fails; nothing is left out without a word.
- A package that never lands leaves main's own bake available.
- The bake of a published game release is never removed by a tool.

## Validation

Tests with a local stand-in for GitHub's release files, never the real one: push, pull, missing file, wrong bytes, a push cut off half-way.
Existing: `tests/test_store_check.py`, `tests/test_store_upload.py`, `tests/test_release_app_data.py`. No bake: an already baked world is packed and
pulled back.

## Decisions and evidence

- Decided, the user, 2026-12-30: release files, a new one each time (quote above).
- Measured 2026-12-30: one bake is 67 files, 552 MB; as one zstd archive (level 6) 526 MB, under GitHub's 2 GiB limit for one file.
- 156 different bakes landed on main in the 30 days before. Keeping every one is about 80 GB a month. GitHub documents no limit on the total size of
  release files, and at most 1000 files on one release.
- 3 of the 16 tags `v*` still have their baked world in the store clone on arch; for the other 13 it is gone there.
- Which bakes stay: those of published game releases for good; of the others those that main or an open branch names, and the last few. Proposed by the
  session "Repository sizes"; the user, 2026-12-30: "I guess we should go with your general plan too" (read as agreement to this as well).
- Precedent for files on a draft release: `tools/release/native_store.py` (`ci-native`).
- Code that knows the branches: `tools/store_check.py`, `tools/store_upload.py`, `tools/feed_backfill.py`, `tools/release/macapp/app_data.py`,
  `tools/land.sh` (upload-world, verify-record, world-pending), `tools/publish_pending.sh`.

## Plan (2026-12-30, session "Repository sizes"; not built)

The release file is a **git bundle of the same parentless commit** the branch holds today, named `world-<id8>-<commit12>.bundle`. A fetch from it gives
the identical commit, so `data/store.json`, `world_rev()`, `git_bytes()` and `app_data.py` keep reading the store clone as they do now.
Tried on the bake 3d11c681c17e: 525 MB, 21 s to make with `-c pack.window=0` (52 s without, the same size), 10 s to fetch from the local file; fetched into an empty repository: the same commit, 67 of 67 files with the right sha256. A
bundle cut off and one with 8 bytes changed are both refused by git, and no ref is made. Script: `<storage>/fix2397/bundle/check.py`.

1. **Where**: assets of one draft release of the store repository (as `ci-native`), so no tag and no player sees them.
2. **Push** (`stage_world()`, `upload_world()`, `send_world()`): the staged commit is bundled and uploaded, then read back by name and size, before main names
   it. An asset with that name and size is not sent again; one with another size is an upload cut short and is sent anew.
3. **Pull** (`fetch_world()`, `world_rev()`): when the clone lacks the recorded commit, download its bundle and fetch from it into
   `refs/indemma/worlds/<commit>`. A bundle that is missing or refused by git is named and the pull fails.
4. **Checks** (`verify_record()`, `world-pending`, `land.sh`): "is the recorded commit's file on the release" instead of "is the branch at it".
5. **Which stay**: one function lists the bakes named by the `v*` tags, main and the open branches, plus the last five. Only a separate command
   removes others, it prints them first, and it stops when it cannot read a tag or a branch.
6. **Change-over**: for one round the push writes the file AND the branches, so that branches with the old tool still pull. The branches go with the
   switch to the new repository (FIX.2397), which then never gets them. First upload: main's bake and those of the three tags still on arch.
7. An ADR replaces the decision of 2026-10-29.

Order: on top of `fix/2397-store-duplicates` (same files), after that landed. Changes `tools/store_check.py`, so its landing asks for a bake
too: ride with one that runs anyway. The landing session agrees (2026-12-30, board 165ebd9909b9): hand it over like any landing, but not while a
package is queued or running.

## Handoff / resume

Updated: 2027-01-01
Commit: two branches, together byte for byte the reviewed 6cabc23642 (split because a changed land.sh lands alone and this needs a bake: together they would
cost a bake of their own). A: feat/915-world-files @ 0ffd0abcf5, the release files, the pull and the command, rides with a bake that runs anyway. B:
feat/915-send-after-landing @ dd30c69b28, land.sh starts the send; after A is on main it lands alone without a bake (merge main, gate). Until B has landed run
`tools/store.sh world-files --send` by hand after a bake landed; the first such run is the first real upload, watch it. A stands, on top of fix/2397-store-duplicates (land after it; it needs a bake for the same reason, ride with one that
runs anyway). First stage of the plan: each landed bake gets its file in the background after the landing, a pull falls back to it, and the branches
`world` and `world-prev` stay. Decision: ADR 0614.
Changed from the plan: the file is sent after the landing, not inside it (pushing a bake as a branch took 5 to 13 minutes in four landings). A bake that is
not sent yet is held in the store clone by a ref.
Validation: a real bake sent to a local stand-in and taken back, 67 of 67 files right (`<storage>/fix2397/files-trial/trial.py`). First review: hold, 5 faults and 8
small ones (`<storage>/fix2397/review915/findings.md`), repaired in 8fa749275a. Second: hold, a bake behind a later merge was missed; repaired in 6cabc23642. Third: land.
To do with the last stage, both small: a bake that can never be sent keeps one of the two places of every run (do not count failed ones); a landed bake still
unsent after 14 days loses its ref without a line in the log.
Landing gate PASSED on the whole (fcff05ebd7, 20 Python modules); A's own gate is running.
A's gate PASSED (19 Python modules), handover_check ok, handed over 2026-12-30 18:05. Orga Small keeps it out of the bake of 2026-12-30 (a fault in publishing the
world would break the package at its end) and takes it with the next bake that runs anyway (board 2fea05499746). Never start a bake for it.
A is on main since 2026-12-31 (package bake1231b). First real uploads 2027-01-01, by hand with `tools/store.sh world-files --send`: 7 bakes, 3378 MB, in the
private draft release `baked-worlds`: main's (b36b1f80), v0.3.1, v0.5.0, v0.6.0, v0.6.1 with v0.6.2, and the landed a87870c5 and f9997caa. 72 to 123 s each, `gh` at
48 MB of memory. All 7 fetched back from GitHub (20 s for 520 MB) into empty repositories: every file's sha256 right (`<storage>/fix2397/round_trip.py`).
11 release bakes have no file and are not in arch's clone: v0.0.1, v0.1.0, v0.2.0, v0.2.1 (also v0.2.2), v0.2.3, v0.2.4, v0.3.0, v0.4.0 (also v0.4.1), v0.4.2, v0.4.3, v0.5.1.
The laptop's store clone may still hold some of them (not looked: offline since 2026-12-29). When it is back, before any git cleanup there:
`git cat-file -t` for 60ecb8df dc9aa9f8 93a8328f 42bf9387 3679c7d2 366d473d 62493881 cebd927f 11c99bdb 24d5d25a 616dc369; what it holds is sent from there.
B is on main since 2027-01-01 05:24 (83cb6d2e28). No landing ran since, so its first background send is not seen yet.
Last stage and the code for the switch: branch feat/915-store-switch, worktree mume3d-store-switch. A bake is only a release file: `upload-world` sends it
while the gate runs, main is pushed only when it is there, `land.sh` unchanged. The address comes from data/store.json, a guard sits in each store clone,
`tools/store_switch.py` builds and fills the new repository and changes a clone over. Both small leftovers are done (failed bakes no longer take the places
of others; a held bake is sent however old it is).
Rehearsed 2027-01-01 with the real store's content against a local repository (code of 793d486110): 3708 MB in 8 commits instead of 6396 MB, built in 101 s; 163719
files of main's record, of the five releases that still have their bake and of the newest content compared by sha256, 0 bad, none stored twice
(`<storage>/fix2397/rehearse.sh`, `check_new.py`).
Review in three rounds (`<storage>/fix2397/review915/findings-switch.md`): hold on 9e7dac3cdf with 8 findings, land on 793d486110, land on 30d8b2185c; every new test fails on
the code before it. Left, all small, none can land something wrong: a dirty clone at the old address is told both "push" and "clone" once main names the new store; `store_switch.py
record` in a half-changed clone writes a record that `verify-record` then refuses; a commit made by hand in a clone stopped halfway hides that it stopped (pull then
advises a push: do not, run `clone` again).
Landing gate PASSED on 30d8b2185c (19 Python modules, no Godot test), handover_check ok. Handed over 2027-01-01: feat/915-store-switch @ 30d8b2185c3c56d22e9aeb6a35500a50e95b267c.
On main since 2027-01-01 20:41 (0821cb0411, package bake0101b). First bake saved only as a release file: world-83422f1b-2844bfbad62b.bundle, 540 MB, sent by the landing's
background upload before main was pushed.
The store moved on 2027-01-02 (FIX.2397): all 10 bakes are release files of `indemma-release-kit`. A pull into an empty worktree from GitHub took its bake from the release file: 67 files, 0 bad.
Next action: the 11 old bakes the laptop may hold (asked on the board, 5cb47cc1e187); then close.
Blockers / unverified: none for the code.

## Independent review 2026-12-30 · 6cabc236424b · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- day: 2026-12-30
- sha: 6cabc236424b
- verdict: land
- check: test_store_world_files.py
- remaining: the store branches go with the switch to the new repository; two small things in the hand-off
- source: <storage>/fix2397/review915/findings.md
- recorded_by: afbcd126-1744-5fc6-b9a8-1d68f64c9df8

## Independent review 2027-01-01 · 30d8b2185c3c · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- day: 2027-01-01
- sha: 30d8b2185c3c
- verdict: land
- check: test_store_switch.py, test_store_upload.py
- remaining: the landing with a bake that runs anyway; three small leftovers in the hand-off
- source: <storage>/fix2397/review915/findings-switch.md
- recorded_by: afbcd126-1744-5fc6-b9a8-1d68f64c9df8
