---
id: "FEAT.326"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.326 — land_package --resume: a failed package keeps its branch and bake, takes fixes on top, rebakes only what they touch
## Goal and scope

The user, 2026-11-19, after packages m1119j..n each failed and each rerun baked the whole world again from scratch:
"I thought we aligned that we will not throw stuff out, but continuously work on one branch" (the 11-18 rule: one
branch, bake once, look, test, land without rebake).

`tools/land_package.sh --resume NAME [BRANCH...]`: when package NAME failed, keep its branch land/NAME, its landing
worktree and its release bake; merge the listed branches' new commits (the fixes) on top; rebake only the steps
`bake/stale.py` says the fix commits touch (nothing for a test-only or docs fix); rerun the failed check and the gate;
land. Owned paths: tools/land_package.sh, tools/land.sh (only what --resume needs), docs/manual/landing.md.

## Acceptance

- A failed package leaves land/NAME, its worktree and its bake in place (today: the next run starts from origin/main).
- `--resume NAME` after a test-only fix lands without any bake step; after a data fix it reruns only the stale steps.
- If main moved since the failed run, --resume merges origin/main too and lets stale.py decide what that adds.
- A plain rerun (no --resume) still works as today.

## Validation

A dry case: a package with a deliberately red python test, fixed on its branch, resumed: the log shows no bake
steps. tools/quick_gate.sh. No full package run needed beyond the first real use.

## Decisions and evidence

storage/packages/m1119j..o/steps.log: five reruns, each a full apply (16 min) and bake (~25 min) for fixes that were
a test list, a ticket id, a pushed branch and one bake rule.

## Handoff / resume

Updated: 2026-11-19 23:30 CET
Commit: none
Implemented: nothing yet (ticket by the coordinator)
Validation: none
Next action: one Sonnet worker in its own worktree, after package m1119p ends
Blockers / unverified: none
