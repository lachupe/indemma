---
id: "FIX.686"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-28; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.686 — A resumed package can publish a world whose release verify never passed
Reported by: Codex organisation review, 2026-11-28
Related: FIX.671 (package recovery publishes a verified world whose store push failed)

## Goal and scope

A resumed package (`tools/land_package.sh --resume`, last phase land/bake/publish) publishes data/world through
`tools/publish_pending.sh` when `tools/store_check.py world-pending` says 0. That check held the world to a coherent,
input-fresh manifest only. `bake/release.sh` writes the manifest at step 9 ("manifest again"), before step 10 verify, so a
run that failed or was interrupted in verify still qualified, and its world could be pushed without ever passing verify.
Had the push been skipped instead, the same fresh-looking world could have landed through tools/land.sh ("no bake needed").

Owned paths: `bake/release.sh` (step 10), `tools/store_check.py` (`VERIFIED`, `mark_verified`, `unverified`,
`world_pending`, command `verified`), `tools/publish_pending.sh`, `tools/land_package.sh` (2b), `.gitignore`.

## Acceptance

- One rule: release step 10, when verify passes, writes `data/world/verified.json` naming the sha256 of the manifest (which
  names every output by its sum) and of world.json (git-kept, not a manifest output), and the verifier's code key
  (`bake/manifest.py code_key('world_bake')`: tools/world_bake.py and every module it imports, bake/verify.py among them);
  the old stamp is removed before step 10.
- world-pending says 4 for one unpublished world without a matching stamp (missing, another manifest, another verifier);
  publish_pending exits 2 and land_package stops the package there (failed phase publish), naming the rerun:
  `bake/release.sh --run --from=10 --no-push`, then `--resume` again, or the package without `--resume`.
- A world data/store.json already records (step 11 pushes only after verify, or a world baked before the stamp) needs no stamp.
- publish_pending: a failing `git add`/`git commit` of data/store.json is exit 3 (the package stops), not "unchanged".

## Validation

`tests/test_store_check.py`: a verify failure after the manifest is refused; a matching stamp is accepted; a stale stamp
(another manifest), a change to a verifier module only, and a changed non-grid world.json field are refused; a published
world needs no stamp. `tests/test_publish_pending.py`: an
unverified world stops (exit 2), a failing record commit is exit 3. quick_gate and handover_check. No bake: no bake output
changes; the next release writes the stamp.

## Decisions and evidence

- The stamp lives beside the manifest, git-ignored and not a world-pack file (the pack lists its files by name).
- The package stops rather than running the verify itself: a verify that failed fails again, and release.sh --from=10 is the
  one place that verifies and stamps.
- Credit: Codex organisation review, 2026-11-28 (channel, laptop 19:14 and 19:17).

## Handoff / resume

Updated: 2026-11-28
Commit: branch fix/publish-needs-verify
Implemented: verify stamp from release step 10, required by world-pending; land_package stops on an unverified world; loud
record commit in publish_pending.
Validation: tests above; gate in the hand-over.
Next action: land (no bake).
Blockers / unverified: the first real resume after a failed push or verify.
