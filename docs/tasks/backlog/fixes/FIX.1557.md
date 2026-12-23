---
id: "FIX.1557"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Laptops mume3d main sync"
verification: {"scenario": "After an update of 1800 files with native/ and assets among them the libraries are built, the import runs and the output says what is missing"}
topic_plan: "self"
fast_check: "tests/test_sync_checkout.py"
deep_check: "one sync of the laptop checkout over a big diff"
implementers: ["1f10acee-1e61-4d44-8c73-c32b8deb5c17", "Laptops mume3d main sync"]
review: {"reviewer": "Fresh Sonnet reviewer for FIX.1557", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "04fde576a678", "verdict": "land", "check": ["test_sync_checkout.py"], "source": "reviewer's two reports to the session Laptops mume3d main sync, 2026-12-23 (first a hold at 63ed4dbdc5, met)", "topic": {}, "recorded_by": "1f10acee-1e61-4d44-8c73-c32b8deb5c17"}
stage: "baking"
branch: "fix/sync-checkout-misses-1223"
worktree: "mume3d-syncfix"
stage_note: "package nb031b"
assignment: {"session": "1f10acee-1e61-4d44-8c73-c32b8deb5c17", "name": "Laptops mume3d main sync", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-syncfix", "branch": "fix/sync-checkout-misses-1223", "started": "2026-12-23T11:36:31Z"}
---

# FIX.1557 — sync_checkout skips the native build and imports after a big update, says the libraries are in place, and moves the code under a running game
## Goal and scope

Request: the user, 2026-12-23: "Go over the whole log of the current session, fix all error". The game's log of 12:30 held script errors
of old and new code read together, and the 12:12 log a missing libband_body.so.
Outcome: tools/sync_checkout.sh does every step an update needs, says what is missing, and never moves the code under a running game.
Evidence: update 9bb3d5e71c..53801977dd, 1848 files, 2 under native/: matches() said no in 199 of 200 tries (printf | grep -q under
pipefail). The output said "native libraries in place" with libband_body.so absent. The merge to be9342e04f came 9 s after the game's start.
Depends on: none.
Constraints: exit codes of the script's callers (land.sh, land_package.sh, verifier.sh, remote_gate.sh, worktree_setup.sh) stay.
Not covered: a merge by hand beside the script; the same printf | grep -q lines in tools/land.sh (729, 731, 749, 757) and git | grep -q
lines there and in land_package.sh, where a wrong answer can skip a retest: a separate ticket.

## Acceptance

- After an update of thousands of files, native/ and asset files among them are found: the build is allowed and the import runs.
- A library that is not there is named in the output, never called in place.
- `--to` refuses with 75 and moves nothing while a game runs from that checkout, and moves once it is closed.

## Validation

Fast: tests/test_sync_checkout.py (three tests, each red before the fix).

## Independent review 2026-12-23 · 04fde576a678 · Fresh Sonnet reviewer for FIX.1557

- reviewer: Fresh Sonnet reviewer for FIX.1557
- model: Claude Sonnet
- day: 2026-12-23
- sha: 04fde576a678
- verdict: land
- check: test_sync_checkout.py
- source: reviewer's two reports to the session Laptops mume3d main sync, 2026-12-23 (first a hold at 63ed4dbdc5, met)
- recorded_by: 1f10acee-1e61-4d44-8c73-c32b8deb5c17
