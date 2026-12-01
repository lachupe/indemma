---
id: "FIX.650"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.650 — The tower's way down into Moria and Moria's way up out to it not paired both ways at 38942 (big_places_smoke)
## Goal and scope

Durin's Tower (mume:9991446) and Beneath the Tower (mume:12779453, in Moria): the tower's way down should be the way into Moria and Moria's way up the way out to the tower, both ways. On the s1125s map the way down reads {space: space:moria, member: 38942} and the way up reads {} (no door).

## Acceptance

- layout.way_door() pairs both ways: down into Moria at Beneath the Tower, up out to the tower's space.
- The KNOWN FIX.650 line in big_places_smoke is gone and the `check` is hard again.

## Validation

Godot smoke `big_places_smoke` (tests/run_all.sh --out=DIR big_places_smoke): the KNOWN FIX.650 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red in the s1125s gate (new map nazgum-faine 2026-11-25; storage/tmp/indemma-gate-795396); not known on main (the gate ran this smoke only because the map touched data). The member 38942 is not Beneath the Tower: the way down leads to another Moria room on this map, or the room keys moved. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-11-25 (Europe)
Commit: fix/map1125-gate (the check made report-only)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet; the check reports KNOWN FIX.650
Validation: none
Next action: find the cause and fix it
Blockers / unverified: none
