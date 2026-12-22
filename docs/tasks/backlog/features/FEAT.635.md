---
id: "FEAT.635"
kind: "feature"
status: "done"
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
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "a412738078eb8902712965d146d143b5a9fdb04f9fd8354ff279f91cabcd6801", "topic": {}, "checks": {"ticket-1": ["pass", "branch_activity keys by name and SHA. Live Landings grouped feat/topic-activity c10a59eabe as origin and local together with FEAT.639. Page fixtures cover quiet and divergent tips."], "ticket-2": ["pass", "Live machine filtering reads tracked dirty worktrees independently of branch membership. Stale snapshot tests passed."], "ticket-3": ["pass", "Activity rendering escapes values and leaves landing_requests untouched. Page isolation tests passed."], "fast_check": ["pass", "test_status_board and test_status_page passed including branch activity."], "deep_check": ["pass", "Rendered Landings listed active tips while Waiting was empty. Verified local and remote grouping separately from requests."], "test": ["pass", "Recent, quiet and dirty groups are separate in branch_activity and the page tests."], "regression": ["pass", "Reviewed 1c49544486 and caller. A mismatched event SHA cannot refresh a divergent tip. Local branches never enter the origin request lookup."]}}
closed: "2026-12-16"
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

## Independent review 2026-12-16 · 1c495444867f 2026-12-16 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · branch_activity keys by name and SHA. Live Landings grouped feat/topic-activity c10a59eabe as origin and local together with FEAT.639. Page fixtures cover quiet and divergent tips.
- ticket-2 pass · Live machine filtering reads tracked dirty worktrees independently of branch membership. Stale snapshot tests passed.
- ticket-3 pass · Activity rendering escapes values and leaves landing_requests untouched. Page isolation tests passed.
- fast_check pass · test_status_board and test_status_page passed including branch activity.
- deep_check pass · Rendered Landings listed active tips while Waiting was empty. Verified local and remote grouping separately from requests.
- test pass · Recent, quiet and dirty groups are separate in branch_activity and the page tests.
- regression pass · Reviewed 1c49544486 and caller. A mismatched event SHA cannot refresh a divergent tip. Local branches never enter the origin request lookup.
