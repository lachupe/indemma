---
id: "FIX.1074"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.1074 — Landing tools: the merged tree's own tools after the merge, a package record no reader deletes, a layout rule for the side probe, --after-package keeps waiting, resume at the failed phase
## Goal and scope

The coordinator, 2026-12-11, verbatim (the user wants them fixed): "Tool faults from pkg26 (7 tool runs). The user wants them fixed.
I'm landing pkg26 by hand from now on, and the rule is: after 1-2 failed attempts, land by hand and fix the tool after. Please take
the landing-tool faults (1, 2, 3 and 5) as one ticket and branch; it lands alone between packages:
1. land_package.sh re-execs "$here/tools/land_package.sh" (line 144), and its in-line calls (python3 -m bake.count_bands, line 421)
   run main's code over the merged tree. A package that moves bake modules (PERF.91) breaks the tool that lands it. The package's own
   steps should run from the landing worktree's tools, or the tool should resolve module paths from the merged tree.
2. godot_slot.sh --package-status is blind to a package run from a renamed copy of the script (your replay overlapped pkg26-r4).
3. preflight's side probe runs the new code on the kept world, so any folder-layout change (shell_rooms.json missing) fails it. It
   needs a layout-change rule, not a hand-held --sides-probe=warn.
4. Store leftovers in the landing worktree. Done: FIX.1071 landed.
5. land.sh --after-package exits 2 when the next package starts during its wait. It should keep waiting until its own wait time runs
   out (nb2 and nb2d both dropped this way).
Also: each --resume reruns merge, specs, found, preflight and gate (about 20 min) even when the failure was in preflight itself.
Resume should start at the failed phase."

Owned paths: tools/land_package.sh, tools/godot_slot.sh (the package record), tools/land.sh (--after-package), tools/preflight.py and
tools/preflight.sh (the side probe), tools/package_status.py (reads the package through godot_slot.sh).

Fact and owner: new: machine.package_live (tools/godot_slot.sh), machine.package_phases (tools/land_package.sh).

## Acceptance

- After the merge, every step of a package runs from the landing worktree's own tools/land_package.sh (a branch that moves the module
  the tool names lands; tests/test_land_package.py).
- A package is live while its lock (godot-slots/package.live) is held; a reader in another pid namespace sees it and removes nothing
  (tests/test_godot_slot.py).
- A kept world that predates this code's layout gives the side probe's own outcome LAYOUT CHANGED and the preflight passes; a side-rule
  red still fails (tests/test_preflight_sides.py, tests/test_package_prechecks.py).
- land.sh --after-package=MIN waits through packages that follow each other until its own MIN runs out (tests/test_landing.py).
- --resume starts at the first phase not done; a merge that brings new commits runs the phases after it again (tests/test_land_package.py).

## Validation

Tests seen failing on the old code first (land_package 3 of 4, godot_slot 2 of 4, landing 2, preflight 5+1). Gate: quick_gate plain,
GATE_JOBS=1, then handover_check. No package, bake or landing runs from this branch.

Named checks: tests/test_land_package.py asserts that every step of a package runs from the landing worktree's own tools after the merge; tests/test_godot_slot.py asserts that a package is live while its lock is held and a reader removes nothing.

## Decisions and evidence

- ADR 0323. Findings: `<storage>/bake-model/switch/landtools/FINDINGS.md`.
- (2) was not the renamed copy: the copy wrote the record like any run; a check from a session in its own pid namespace (Codex's
  sandbox) could not see the package's pid and deleted the live record (proven on a scratch slots folder).
- Follow-up (not here): slot charges, slot queue tickets and job.sh queue entries are cleaned by any reader judging a pid the same way.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/landing-tool-faults
Implemented: see Acceptance.
Validation: pending gate.
Next action: gate, hand over; the coordinator lands it alone between packages.
Blockers / unverified: none

## Check 2026-12-17

Verdict: done. Landed by merge 66caa829b6 (commits 96bb4d38f4..10fd62c599): package_live in tools/godot_slot.sh, LAYOUT CHANGED in
preflight.py, --after-package waits in land.sh, phases and the merged tree's own tool exec in land_package.sh. Its six covering test
modules pass on main (158 tests). The open follow-up is FIX.1168.

## Reconciled 2026-12-18 (Stabilize)

Verification (review owed), not closed. Tools only: landed by merge 66caa829b6 (96bb4d38f4..10fd62c599). The 2026-12-17
check (<storage>/ticket-analysis-1216/oldbugs-25-results.md) found all five acceptance points on main and its six test modules green
(158). No independent review is on file, so it is not closed: a fresh reviewer reads the check and closes it. Nothing to picture.
Follow-up FIX.1168 stays open.

## Closed 2026-12-18 (Stabilize)

Independent review: <storage>/ticket-analysis-1216/review-tools3-1218.md, verdict CLOSE (tools/tests only, landed on main, nothing visible to judge).
