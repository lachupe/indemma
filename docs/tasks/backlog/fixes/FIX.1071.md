---
id: "FIX.1071"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b1609173e19c 2026-12-11"
proven: "cfab189290bd 2026-12-11 test_store_check.py"
closed: "2026-12-11"
---

# FIX.1071 — A failed package leaves its branch's store files in the landing worktree
## Goal and scope

Reported 2026-12-11 by the Meshy 7.5 announcement review session, agreed with the Coordinator. A package's branch can name
newer store packs in data/store.json (mapedit/temple-hill-1211: 38 new meshy-east-temple/meshy-mapedits props files and new
east-temple murals). land_package's sync pulled them into the shared landing worktree; the package failed in land.sh, the
worktree went back to main's data/store.json, and nothing pulled again. The ignored pack files stayed, and the next
package's test_model_stand_ins failed ("model files without a stand-in row"). The Coordinator moved three runs' leftovers by
hand (<storage>/tmp/temple1211*-leftovers). Evidence: <storage>/packages/temple1211, temple1211b, temple1211c.

Cause: `tools/store.sh check` counted the files a pull placed that the current packs no longer name (FIX.769's dropped
files) only as a note, so it said OK, and tools/sync_checkout.sh, which pulls only when check is not OK, never pulled.
Every checkout that moves back to an older data/store.json (the landing worktree after a failed package, a worktree
switched to main) kept them.

Owned paths: tools/store_check.py (report(), pack_report(), show()), tests/test_store_check.py.

Fact and owner: new: store.checkout_current, `tools/store_check.py:report` (`tools/store.sh check`), read by tools/sync_checkout.sh.

## Acceptance

- A file a pull placed that the current packs dropped makes `tools/store.sh check` NOT OK (exit 1) and is listed.
- sync_checkout then pulls, which keeps the file away in a dated kept set (FIX.769); check is OK after.
- No per-test exclusion; land_package needs no extra step: its sync step (before the gate of every package) runs the pull.

## Validation

tests/test_store_check.py (the FIX.769 case now asserts check is not OK before the pull and OK after); quick_gate.
Live proof: the next package after a failed one whose branch named newer packs.

## Decisions and evidence

- One rule at the source (check), not a pull added at one reset point: every checkout that returns to an older record is
  covered, the landing worktree included (land_package step 3, tools/sync_checkout.sh --from).
- Landing tooling: lands ALONE between packages (the Coordinator).

## Handoff / resume

Updated: 2026-12-11 CET (Bug Fixes)
Commit: fix/landing-store-reset
Implemented: report() returns `dropped`; ok is false while any remains; show() lists them.
Validation: test_store_check 76 OK; quick_gate pending.
Next action: land alone between packages.
Blockers / unverified: no live run yet.
