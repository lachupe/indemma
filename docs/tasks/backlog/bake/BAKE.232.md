---
id: "BAKE.232"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "af654083-97a6-5dbc-ba28-41be259894a9"
verification: {"measurement": "seconds of each part of the push; same tree, manifest and record if code changes"}
topic_plan: "self"
fast_check: "the Python tests of tools/store_check.py"
deep_check: "a push of a full world into a local bare repository"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-232-1227@6d4350a67e"
worktree: "mume3d-bake-232"
stage_note: "PLEASE LAND, no bake; not while a landing or package runs. The world's upload runs beside the landing's gate. Two outside review rounds, faults fixed and tested through land.sh; the last fix checked by the Bake session. Landing gate PASSED on arch. Not yet tried with the real store: the first landing with a bake is the trial; read there how many seconds it saves."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "af654083-97a6-5dbc-ba28-41be259894a9", "machine": "archalpha", "worktree": "mume3d-bake-232", "branch": "perf/bake-232-1227@6d4350a67e", "started": "2026-12-27T09:08:04Z"}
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

## Measured 2026-12-27, and part 2

Measured on arch by the bake worker (storage/bake-review-1221/measure_bake_232.txt): local work about 20 s (hash-object 4.5 s, pack-objects 15.5 s), the rest of the 239 s is the upload. Checked by the Bake session in the store: 512 MB packed for the world of 2026-12-27 03:29, and nearly every large file differs from the world before it, so git cannot send less. Part 2: the upload runs beside the landing's gate (464 s on 2026-12-27) instead of before it, about 220 s less for each landing with a bake. - The world commit and data/store.json are made locally first, as now; only the push to GitHub runs in the background, started by the landing. - Before main is pushed the landing waits for the upload and checks that GitHub's world branch holds the commit data/store.json names. A failed or missing upload stops the landing with a clear line; main never names a world GitHub lacks. - The store's own lock is held until the upload has ended, so no second push or pull meets it. A stopped or failed landing leaves no upload running, and a resumed one checks GitHub first and sends only what is missing. - world and world-prev move in one atomic push, with main's own world kept as now (FIX.791, FIX.853). - bake/release.sh and tools/store.sh push called by hand stay as they are: they return when the upload is done. Tests, against a local bare repository: upload ends before the gate, after the gate, fails, and the landing is stopped in the middle.

## Note 2026-12-27

Part 2 delivered: perf/bake-232-1227 @ b76b939e30 (off origin/main c7a5ea6b09). Implemented parallel store upload beside land.sh's after-bake gate with all four review additions: (1) Both world and store main: tools/store_check.py push --stage-only builds the world commit locally (delegated to tools/store_upload.py build_world_commit/stage_world), records both world and store main commits in data/store.json + staged-upload.json without pushing; tools/store.sh upload-world pushes atomic world+world-prev (FIX.791/853) AND store main if not yet on origin, then verifies both commits on origin via origin_head/merge-base. Every path out of land.sh that pushes main (--no-tests included) runs verify_store_record (tools/store_check.py verify-record) right before git push HEAD:main. Manual bake/release.sh and tools/store.sh push stay synchronous. (2) Staged local ref: stage_world pins refs/indemma/staged-world so prune cannot collect the world commit after an hour; upload_world rebuilds from data/world only as fallback and deletes refs/indemma/staged-world + staged-upload.json after verified upload, then runs reflog expire + prune under store_lock. (3) Gate store-lock audit: quick_gate.sh never invokes store.sh/store_check.py; worktree_setup.sh --check calls store_check.py world-ready (not in store_lock commands pull/push/record/upload-world); test_store_check/test_store_pack_push/test_provenance_store use temp MUME_STORE_REPOs (and their two real-checkout checks are read-only without store_lock); rented.sh runs on vast-9950x with no local store checkout. Zero gate test or tool waits on or fails from indemma-store.lock during the upload. (4) Hard kill, stop, logging & tests (tests/test_store_upload.py, 9/9 passed on arch and vast-9950x against local bare repos): stage/upload parity + prune protection, fallback rebuild, lock contention under concurrent upload, land.sh upload ending before gate, upload ending after gate, upload failure (main untouched), SIGTERM stop (kills/reaps upload process group, resume uploads missing world), SIGKILL hard kill (upload finishes under lock, second landing waits and reuses commits on origin), and --no-tests refusal on unpushed world commit. Upload writes its own log (<common>/store-upload-<branch>-<pid>.log); land.sh prints one line for start, end with seconds, and failure. Tests: ruff clean (0 new), ruff format 0 diffs, bake data/world fresh. On arch: test_store_upload (9/9), test_store_check + test_store_pack_push + test_provenance_store + test_landing (176/176), test_land_package + test_publish_pending + test_bake_recipe (107/107) all PASSED. On vast-9950x rented landing gate: 16/17 Python modules passed (including test_store_upload, test_store_check, test_file_sizes, test_undefined_names, test_write_guard, test_tools_conventions); only test_landing.test_a_game_running_from_the_shared_checkout_keeps_its_code_and_the_landing_exits_7 failed on vast-9950x due to a pre-existing python-build-standalone symlink quirk (Godot_test -> /workspace/venv/bin/python3 fails to find /install/lib/python3.14 encodings; passes 82/82 on arch).

## Note 2026-12-27

Round 2 (2ee0a961fe) addresses all 6 findings from review-232.md: red-on-b76b939e30 proven in storage/bake-review-1221/red_232_on_b76b939e30.txt; push --stage-only now pushes store main synchronously before write_record; deleted upload-world rebuild fallback; verify-record and upload-world read HEAD:data/store.json; per-commit staged refs refs/indemma/staged-world/<sha> with 2-day expiry; STORE_UPLOAD_TIMEOUT (1800s), log retention, and world_commit_changed guard in land.sh; docs/manual/landing.md updated. 304/304 Python tests green on arch (incl. 14/14 test_store_upload, 82/82 test_landing), rented --landing gate 16/17 (only accepted vast-9950x standalone-Python test_landing exits_7).

## Note 2026-12-27

Round 3 (6d4350a67e) addresses all 4 items from review-232.md Round 2: upload_world fetches origin/main and queries main_world(repo, root) first (saved value fallback only), proven red on 2ee0a961fe in storage/bake-review-1221/red_232_round3_on_2ee0a961fe.txt; missing-staged-world message updated to exact working command (tools/store.sh push --only=world --take-mine, commit data/store.json, then run land.sh again) and executed in test; TIMED OUT line says 'run land.sh again' and test verifies push process gone and lock free; added tests for main moved during gate and another world pushed over ours. 307/307 Python tests green on arch (17/17 test_store_upload, 82/82 test_landing), rented --landing gate 16/17 (only accepted vast-9950x test_landing exits_7).
