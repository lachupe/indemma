---
id: "FIX.1042"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1042 — way_placement_smoke red on main: a stale stacked-pair check and default ways in the south half
## Goal and scope

tests/way_placement_smoke.gd (map tier, not in the after-bake set) is red on main's world and on the pkg15bake world:
- "Every stacked pair's two ends stand at one point: 15 of 802 apart": the check compares the two rooms' own spots, the
  rule before a379302a74; FIX.1032 names it stale. Port it to one point of the plan, as tests/test_way_columns.py has it.
- "No way placed by default stands in the south half": main 6600:down; the pkg15bake world 17502:up, 95818:up. Likely the
  FIX.1032 rule (a way up to a stacked room stands inside the room above's rectangle) against the default rule (north
  half); decide which rule owns a way up under a room above and make the check ask it.
- main only: "the lower end's way up is drawn there and the upper's way down is the arrow alone: default / default" and
  "described / default".

Real fault or stale test: mixed; read from the smoke's log, 2026-12-10 (Bug Fixes), runs alone with MUME_WORLD_FINE on
both worlds.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Decisions and evidence

Stacked pairs: tests/test_way_columns.py already holds the rule on the baked ends in plan units (room rectangle and
scale); the smoke's copy compared the two rooms' own spots (the rule before a379302a74). The copy is deleted, one
check of one rule. South half (probe 2026-12-10 on main 690c73d5d4: 17502:up ladder at [6.05,-0.8] leaned on its north face; 95818:up hole
at [2.06,-5.31]): WayRules places a default way in a north slot (place_in_slot "ne"/"nw"), then four movers may shift it
on purpose: inside_stand/shorter_walk where the land holds the room, arrange(), clear_of_rooms() and lean(). The anchor
keeps placed_by "default" after a mover, so the smoke's "a default way stands north" rule cannot tell them apart.
Decision needed from the ways owner: the anchor names the rule that last moved it (e.g. `moved_by`), and the check
reads that; not changed in this batch.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: stale stacked-pair copy deleted (test_way_columns.py holds the rule)
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: ways owner: name the last mover on the anchor; then the south-half check reads it.
Blockers / unverified: <explicit, or none>
