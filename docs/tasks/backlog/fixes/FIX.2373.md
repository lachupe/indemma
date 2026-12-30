---
id: "FIX.2373"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The acceptance's click or press acts at once on what the player aimed at"}
topic_plan: "self"
fast_check: "click_views_smoke"
deep_check: "landing gate"
track: "Bugfixing"
---

# FIX.2373 — Right click on a heap or herb patch marker does nothing
## Goal and scope

Request: a session, 2026-12-30, from reading the code of aiming and clicking (details in the notes below).
Outcome: a right click on a heap or herb patch marker opens its list, as a left click does (decided by Bugfixing, 2026-12-30).

## Acceptance

- A right click on the marker of a heap and of a herb patch opens the same list as the left click; a check red before.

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

GroundItemsView.loot_at() gives a marker without a row, so CommandRunner has no item and stops. A right click on the thing's own picture works. Decide: open the list as a left click does, or stay silent. Source: analyse-aiming.md, section 3.
