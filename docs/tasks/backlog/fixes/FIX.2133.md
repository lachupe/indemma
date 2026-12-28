---
id: "FIX.2133"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The size sdraw group foresees equals the size the new layout draws"}
topic_plan: "self"
fast_check: "room_moves_smoke"
deep_check: "quick gate landing"
---

# FIX.2133 — sdraw group says a nested miniature's footprint does not hold it when it does (tools/edit/ops_groups.gd)
## Goal and scope

Request: found by the independent review of FIX.1951, 2100 and 2111 on 2026-12-28 (storage/bugfixing-ten-1227/review.md on the laptop); the user the same day: "File and fix. Write the tickets, then fix all three here, with review and tests"
Outcome: `sdraw group` says a nested miniature loses its shape only when it does, with the size it will really be drawn at, and writes no scale it does not need.
Cause: nested_footprint() hands fitted_basis() a size in cells and that divides it by Grid.SIZE again.

## Acceptance

- The size the tool foresees for the Small Street in Hobbiton's square equals the size the new layout draws it at, and the message names that size.

## Validation

room_moves_smoke with --map (parked, named by hand)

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
