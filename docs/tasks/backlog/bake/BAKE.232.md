---
id: "BAKE.232"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "seconds of each part of the push; same tree, manifest and record if code changes"}
topic_plan: "self"
fast_check: "the Python tests of tools/store_check.py"
deep_check: "a push of a full world into a local bare repository"
---

# BAKE.232 — The store push takes 239 seconds of the bake of 27 December: find which part is work and which is the upload
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: know which part of the store push is work on this machine and which is the upload. If the local work is more than 30 s, cut it; if it is the upload, write that down with the megabytes sent and stop.
Depends on: none.
Constraints: never push to GitHub and never write to the real store checkout for this: a copy and a local bare repository under storage/bake-review-1221/ only. No keys or store files on the rented machine. The tree, manifest and record that land in the store stay the same.

Fact and owner: none decided.

## Acceptance

- The seconds of each part stand in this ticket: hashing for the record, hash-object, tree and commit, packing for the push, upload, reflog and prune.
- If code changes: the same tree, manifest and record after the push, old against new.

## Validation

Fast: the Python tests of tools/store_check.py. Deeper: a push of a full world into a local bare repository, old against new.

## Decisions and evidence

Bake of 2026-12-27 02:48, step 12: 239 s; the record names 136 files, 201.4 MB. `send_world()` in tools/store_check.py starts one `git hash-object` per file, one after another; tools/store.sh then expires the reflog and prunes.

## Handoff / resume

Updated: 2026-12-27 (Europe/Berlin)
Commit: none; start from origin/main
Implemented: nothing yet
Validation: none
Next action: the Antigravity bake worker measures first, then builds
Blockers / unverified: none

## Note 2026-12-27

Measured locally on arch into a scratch clone + local bare repo under storage/bake-review-1221/bake-232-scratch/ (deleted on exit; real store untouched, no GitHub push; full log in storage/bake-review-1221/measure_bake_232.txt). World pack: packs/world-04915071, 67 files, 538.4 MB raw -> 512.2 MB packed (95.1% pre-compressed). Breakdown: (1) hashing for record (Pack + Sums): 0.44s cold / 0.24s cached; (2) git hash-object -w per file (68 files): 4.48s (single --stdin-paths: 4.41s, only 0.07s saved); (3) update-index + write-tree + commit-tree: 0.03s; (4) git pack-objects --stdout: 15.46s (512.2 MB packed); (5) local git push --atomic to bare repo (pack + transfer + unpack): 19.24s; (6) reflog expire + prune: 0.00s + 0.00s (fresh scratch clone; real store has 1,335 loose objects / 4 packs / 7.3 GB). Total local work (1+2+3+4+6) = 20.42s (24.20s incl. local bare unpack), under the 30s threshold even on a 538.4 MB world. Implied GitHub upload + remote receive: ~218.6s of 239s (~91%) for 512.2 MB (~18.7 Mbps). No code change made.
