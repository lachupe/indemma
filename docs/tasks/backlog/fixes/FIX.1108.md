---
id: "FIX.1108"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6fd5a91f2586 2026-12-12"
closed: "2026-12-16"
---

# FIX.1108 — Release CI: native_store.py imports bake.shared.gzip_io but the store-libraries job checks out only tools/release (ModuleNotFoundError since c40ec2979d)
## Goal and scope

Restore the release workflow's `store` job by including the Python modules that `native_store.py` imports. Guard every sparse workflow job in `.github/workflows/*.yml` against omissions in the repository import closure of its Python scripts.

## Acceptance

- The `store` checkout includes `tools/release` and the `bake/shared` modules reached by `native_store.py`.
- The guard follows direct and transitive repository imports, including imports inside functions. A failure identifies the workflow job and each missing file.
- The guard fails against `origin/main`'s `release.yml` and passes with the corrected workflow.

## Validation

- `python3 -m unittest tests.test_release_sparse_checkouts`
- `python3 -m unittest tests.test_release_workflow`

## Decisions and evidence

`native_store.py` imports `gzip_io` and `native_cache`. `native_cache` also imports `paths`, which adds no repository imports. Git's default cone mode includes `bake/__init__.py` as a file in a parent directory of `bake/shared`.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: `fix/release-ci-1108`
Implemented: The `store` job includes `bake/shared`. The guard uses the test picker's recursive Python import closure and runs on changes to workflows or any Python file under `tools/` or `bake/`. The live and synthetic checks cover current-repository sparse checkouts, cone directories, non-cone patterns and literal Python invocations.
Validation: The guard reported five missing files for `origin/main`'s `store` job at `940c2b294b` and zero for the corrected workflow. `python3 -m unittest tests.test_release_sparse_checkouts tests.test_pick_tests` ran 32 tests and passed. The additional picker-dependent suites and release workflow check ran 76 tests with six skips because `strace` was unavailable.
Next action: hand over
Blockers / unverified: GitHub Actions release run remains unverified.

## Found 2026-12-12 (release worker, run 48921410803)

CI job "store the libraries by key" fails since c40ec2979d: tools/release/native_store.py imports bake.shared.gzip_io, but the job sparse-checks out only tools/release (release.yml:471), so ModuleNotFoundError bake. The next v* tag run fails the same way. Root fix: one owner of the gzip writer that tools/release can reach (or the sparse paths include what native_store imports), plus a test that native_store imports from a tools/release-only checkout. v0.2.0 stored CI's native-macos-b1a610d1ef7ba04f by hand (sum checked).

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
