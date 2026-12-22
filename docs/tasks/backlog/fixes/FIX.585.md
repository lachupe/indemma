---
id: "FIX.585"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.585 — land_stages.py moves a ticket already at stage user back to shots when a landing's commit message names it

## Goal and scope

2026-11-20: a docs landing that put FEAT.294/295/296 on the user's page (needs-verification, stage user) named them in its
commit message; tools/land_stages.py, run by land.sh, moved all three to stage shots. They were put back by a second landing
whose message did not name them. Rule wanted: a landing never moves a ticket backwards from user (or done); it only moves
tickets the landed code fixed, in fixing/gate/package/baking. Test in tests/ for land_stages.

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Outcome 2026-11-21

`tools/land_stages.py` moves a record only forward in `task_index.STAGES`: one already at the target stage or past it
(live, user) stays, whatever the landed commit messages name. Test `test_a_landing_never_moves_a_record_backwards` in
`tests/test_verify_tickets.py`. The same bug hit again on 11-21 (a docs landing named a ticket on the user's page);
that ticket is put back to user in this branch.
