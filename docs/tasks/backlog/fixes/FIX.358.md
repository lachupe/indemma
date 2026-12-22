---
id: "FIX.358"
kind: "fix"
status: "done"
priority: "P2"
area: "tooling"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.358 — A fresh worktree lacks the gitignored rock.bin and corridors.bin, so the gate's trial verify fails
## Goal and scope

BAKE.20 took data/world/rock.bin and corridors.bin out of the pack (gitignored, bake-only). A fresh worktree therefore has neither, and
quick_gate's trial verify fails with "missing rock.bin" until someone copies them in. tools/worktree_setup.sh or the gate should make or
fetch them.

## Acceptance

- A fresh worktree after tools/worktree_setup.sh passes quick_gate's trial verify without copying files by hand.

## Validation

A new worktree, worktree_setup.sh, then tools/quick_gate.sh --auto with a trial planned.

## Decisions and evidence

Found by the ARCH.18 worker (arch/arch18-dir-layer 567e3591a), filed 2026-11-03 at its landing.

## Done

Fixed at the source: stale.py plan() (the one place release.sh's skip is decided) counts stage 2 fresh only if every output the kept
manifest names is on disk. Missing check-only outputs (rock.bin, corridors.bin, side_kinds.json) start stage 2 at `planes`, the stage that
writes them; any other missing output starts stage 2 full. Stage 1 is unchanged. No copy step in worktree_setup. Test:
tests/test_bake_stale.py (inputs unchanged plus rock.bin missing runs planes). Trial (release.sh --run --no-found --no-push --out=trial)
after deleting both files from a kept trial: stage 1 skipped, "stage 2 starts: planes (outputs missing: corridors.bin, rock.bin)", steps
2, 3, 6, 7 (planes only, 256 s), 8, 9, 10 ran, 379 s in all, verify passed. A first trial with no kept trial is a full bake (788 s).
This also covers the release flow (same plan()).

## Handoff / resume

Updated: 2026-11-03
Commit: see branch fix/fix358-skip-needs-outputs
Implemented: stale.py plan() output check, unit tests
Validation: 174 python modules pass, test_file_sizes passes, trial verify passes
Next action: land
Blockers / unverified: none
