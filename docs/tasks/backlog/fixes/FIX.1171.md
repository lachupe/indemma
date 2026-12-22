---
id: "FIX.1171"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Both cleanup commands refuse writes under the package lock and work after release"}
topic_plan: "self"
fast_check: "Run tests/test_import_cache.py with a held package lock"
deep_check: "Exercise actual file identities in temporary checkouts before refusal and after release. No production bake needed."
implementers: ["01a275e7-9015-79e0-9f03-dfbd5a1bfd9f"]
landed: "32679440991f 2026-12-15"
proven: "ba80a9fc6ee6 2026-12-15 test_import_cache.py"
proof_landing: "32679440991f 2026-12-15"
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "3a5fed14aa0ff734ca3652dd290106774a0cf65eff73f632f4b5873231b8a462", "topic": {}, "checks": {"ticket-1": ["pass", "Import cache main uses the scheduler lock_path and nonblocking flock. test_package_lock_prevents_cleanup_without_godot confirms both writers defer with exit 75."], "ticket-2": ["pass", "test_cleanup_holds_default_lock_until_writes_return checks exclusion during writes. test_failed_cleanup_releases_the_package_lock confirms release on error."], "ticket-3": ["pass", "The early dispatch keeps report, dry runs and ordinary fill outside the lock. Busy checkout and shared cache refusal tests passed."], "fast_check": ["pass", "tests.test_import_cache passed on b6427c749a with the package lock held in the refusal case."], "deep_check": ["pass", "Temporary checkout tests verify file identity before refusal and actual dedupe and prune after unlock."], "test": ["pass", "Both cleanup commands refuse under lock and can change files once released in test_import_cache."], "regression": ["pass", "Reviewed 9bac517e3c, 6dc6fd3501 and 3267944099. Sharing the scheduler resolver prevents a divergent default lock. Godot occupancy guards still run inside the write path."]}}
closed: "2026-12-16"
---

# FIX.1171 — Prevent import cache cleanup from interrupting active landing bakes
## Goal and scope

The user requested “And clean up merged worktrees and branches, delete scratch files, temp files etc”
with Bake at P0. During queue791215a, dedupe renamed identical files in the landing checkout at
20:19:18 CET on 2026-12-15. The import directory timestamp changed during Python step 6w, which
stopped the release bake. The coordinator requested protection throughout the package.

## Acceptance

- Applying dedupe or prune refuses immediately while the package or release bake holds the bake lock, even with no Godot process.
- The lock covers cleanup writes in the opposite order too. After release, cleanup works again.
- Read-only reports and dry runs stay available. Preserve existing Godot checks and normal worktree setup.

## Validation

tests/test_import_cache.py

## Decisions and evidence

Use the existing package lock path and BAKE_LOCK override. This is a tooling constraint with no game facts.
See the queue791215a landing log, step 6w and board report e70140241427. Use temporary checkouts for regression tests.

The guard landed in d54c0bcb6b via 9bac517e3c and 6dc6fd3501 without the landing trailer.
The follow-up verifies lock release on an exceptional cleanup exit and supplies the missing ticket link.

## Independent review 2026-12-16 · 32679440991f 2026-12-15 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · Import cache main uses the scheduler lock_path and nonblocking flock. test_package_lock_prevents_cleanup_without_godot confirms both writers defer with exit 75.
- ticket-2 pass · test_cleanup_holds_default_lock_until_writes_return checks exclusion during writes. test_failed_cleanup_releases_the_package_lock confirms release on error.
- ticket-3 pass · The early dispatch keeps report, dry runs and ordinary fill outside the lock. Busy checkout and shared cache refusal tests passed.
- fast_check pass · tests.test_import_cache passed on b6427c749a with the package lock held in the refusal case.
- deep_check pass · Temporary checkout tests verify file identity before refusal and actual dedupe and prune after unlock.
- test pass · Both cleanup commands refuse under lock and can change files once released in test_import_cache.
- regression pass · Reviewed 9bac517e3c, 6dc6fd3501 and 3267944099. Sharing the scheduler resolver prevents a divergent default lock. Godot occupancy guards still run inside the write path.
