---
id: "FIX.2445"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "A gift given during a read goes once or is told as not sent"}
topic_plan: "self"
fast_check: "inventory_actions_smoke"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "71f6910d8be0 2026-12-31"
landed_work: "2e3b7bc50798"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "514d6a50e0", "verdict": "land", "check": ["inventory_actions_smoke"], "source": "<storage>/topics/bugfixing-1230/review-332.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "71f6910d8be0 2026-12-31"}
stage: "live"
stage_note: "Missing to close: camera unclear: the text of FIX.2445 names MAPEDIT.1784; say whose request it is with task_index.py set FIX.2445 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 A gift given during a read goes once or is told as not sent"
requests: []
dropped_requests: ["MAPEDIT.1784"]
---

# FIX.2445 — A single gift given while the inventory window reads says Sent and never goes
## Goal and scope

Request: found by the reviewer of MAPEDIT.1784 by reading, 30 Dec 2026; not a player's report.
Outcome: a gift given while the inventory window is still reading goes to MUME when the read ends, or the receipt says at once that it was not sent.
Depends on: MAPEDIT.1784 (dc54541a9a, on main since 31 Dec).
Constraints: client only, no bake; nothing is sent twice; a gift goes only to the person it was meant for, who must still be here.

## Acceptance

- A single gift given during a read is sent once when the read ends, to the person it was queued for.
- If the item or the person changed meanwhile, the receipt says Not sent and nothing goes to MUME.
- inventory_actions_smoke pins both.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-30

Found by the reviewer of MAPEDIT.1784, by reading, not tried in the game. inventory.gd began_giving() takes the 'sent' branch when perform_all() queues the move; when the read ends window.can_transfer() is always false for a give target, because model.command_for() knows no give, so the gift is dropped with 'The selected item changed during refresh'. The player sees Sent and nothing went to MUME. A stack is refused with words since MAPEDIT.1784. Acceptance: a gift given during a read either goes when the read ends or says at once that it was not sent; inventory_actions_smoke pins it. No bake.

## Note 2026-12-30

Waits for the ground-tab change of MAPEDIT.1784 (dc54541a9a, not on main), which rewrites the same queue. Way to fix: inventory.gd command_for() names a give for the person the gift was queued for, so the queued gift goes when the read ends; if the item or the person changed, the receipt says Not sent.

## Independent review 2026-12-31 · 514d6a50e0 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 514d6a50e0
- verdict: land
- check: inventory_actions_smoke
- source: <storage>/topics/bugfixing-1230/review-332.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Request link 2026-12-31

only the name of the worktree mume3d-bf-1784, no request (requests none. dropped MAPEDIT.1784, which held camera in room 1482 at 1040:8.73:797:200.7:21.1)
