---
id: "FIX.671"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "282cc6ef5640 2026-12-03"
proven: "af322a2076bc 2026-12-03 test_publish_pending.py,test_store_check.py"
closed: "2026-12-03"
---

# FIX.671 — land_package --resume after a failed store push: the sync swaps in the store's old height grid under the new world.json, so the gate fails on a pack mismatch

Type: task
Depends on: FIX.680
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

After a verified release encounters a world-pack push failure, resume publication from the verified candidate before checkout sync can replace local files. Check the candidate's world manifest and fine-grid hash and the store's acknowledged pack identity.

## Acceptance

- A timeout before the remote accepts the pack retries publication. A timeout after remote acceptance confirms the matching pack. Both resume the same candidate with zero bake steps if its inputs are unchanged.
- A stale grid, mismatching manifest, or changed bake input prevents publication of a mixed world. Report the discrepancy and let the existing planner determine recovery.
- After the store confirms the matching pack, the normal gate and Git landing finish. Preserve the package and local evidence if publication fails again.

## Validation

Simulate the two timeout outcomes and a mismatched grid with a disposable checkout and store fixture. Exercise the package resume entry point. Check that a test-only fix preserves the bake and a real input change is re-evaluated.

## Decisions and evidence

The original coordinator incident is preserved below. Build on FEAT.326 and existing store checks.

Fix (2026-11-28, Orga reshape, branch fix/671-resume-push on FIX.680):
- `tools/store.sh world-pending`: 0 when data/world is one verified world (every world-pack output by its manifest sum, the grid
  world.json names) that data/store.json does not record; 1 recorded; 3 not one world.
- `store.sh push`: where the world branch already holds this checkout's pack but the record does not (a push that reached GitHub
  and timed out after), it records that pack and sends nothing.
- `tools/publish_pending.sh`, run by `land_package.sh --resume` after a failure in land/bake (phase `publish`) before the sync:
  pending and `bake/stale.py` fresh -> push again and commit data/store.json; a failed push stops before the sync; else nothing sent.
- `bake/stale.py`: `mixed_outputs()`: a fine grid that is not the one world.json names (two bakes' files in one folder) makes status
  stale (earliest read) and stage 2's plan `full`, so a world the sync mixed is baked, never landed as fresh. An edited output
  alone stays no change (freshness is the inputs').
Tests: test_store_check (both timeout outcomes; a mixed grid never published), test_publish_pending (the resume step, stand-in
tools), test_bake_stale (another bake's grid is stale).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/landing-tools-wide
Implemented: earlier, before the 2026-12-01 history reset (tools/publish_pending.sh, store.sh world-pending, the
confirmed-push record, stale.py mixed_outputs); proven live on 2026-12-03 by the doors package (commits "Store record of
package doors's verified world (resumed push, FIX.671)"). Closed with FIX.852's branch, which completes the same resume path.
Validation: tests/test_publish_pending.py, tests/test_store_check.py (timeouts, mixed grid).
Blockers / unverified: none
Next action: land (between packages)

## Problem (arch coordinator, 2026-11-27, package s1127b)

s1127b's release bake verified, then its store push failed on GitHub (HTTP 408). `land_package.sh --resume s1127b` reported
"stopped in: land", synced the checkout, and the sync put the store's old `data/world/height_fine.bin` (a61ac581aa4c, main's)
under the new `world.json` (grid 1b6260c3eb85). bake/stale.py saw nothing stale, so no bake; the gate failed in
test_store_check (pack mismatch) and a manual `store.sh push --only=world` refused ("height_fine.bin is not the grid world.json
names"). The bake was lost; round 2 went again as package s1127c (a full bake). Fix: a failed store push is its own resume point
(push again, no sync over data/world), and stale.py treats a baked file that differs from world.json's sha as stale.
