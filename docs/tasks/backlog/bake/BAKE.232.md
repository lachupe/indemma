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
