---
id: "FIX.1171"
kind: "fix"
status: "needs-verification"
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
stage: "live"
branch: "fix/cache-bake-guard-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1171"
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
