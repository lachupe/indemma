---
id: "FEAT.635"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Separate active and quiet unmerged tips and tracked edits without changing Waiting"}
topic_plan: "self"
fast_check: "Run branch activity and page tests"
deep_check: "Compare remote and local tips with the rendered Landings section and check queue isolation"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "1c495444867f 2026-12-16"
proven: "f9273e419899 2026-12-16 test_status_board.py,test_status_page.py"
proof_landing: "1c495444867f 2026-12-16"
stage: "live"
branch: "feat/board-branch-activity"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.635"
---

# FEAT.635 — Separate unmerged branch activity and dirty worktrees from landing requests
## Goal and scope

On 2026-12-16 the user asked “May be we need another addition to the board - work in progress? Or lost branches?” during a cleanup sweep. Show evidence of unfinished work separately from the explicit landing requests in FIX.1175. An old commit alone cannot show whether the branch has been abandoned.

## Acceptance

- On Landings, distinguish recently active unmerged branches from those quiet for at least 24 hours. Show branch, tip, local or origin scope, latest activity and linked tickets when known. A local and remote pair at one tip appears once. Divergent tips stay visible.
- Identify worktrees with tracked edits on live machines even when the branch is merged or detached. Ignore stale machine snapshots.
- Keep this view read-only and separate from Waiting. A quiet branch never becomes a landing request. Escape displayed values.

## Validation

Run tests/test_status_board.py and tests/test_status_page.py. Compare the live lists to unmerged refs, the worktree snapshot and the landing queue after cleanup.

## Decisions and evidence

Use the existing board silence threshold and only the server checkout's local branches. A recent commit or event shows activity, not an assignment. A dirty checkout is evidence to inspect before cleanup.
