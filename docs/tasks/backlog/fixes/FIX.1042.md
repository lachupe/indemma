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
check of one rule. The south-half default ways (6600:down) wait for a probe of their anchors.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: stale stacked-pair copy deleted (test_way_columns.py holds the rule)
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: probe 6600:down placed_by default in the south half; then the drawn-end checks.
Blockers / unverified: <explicit, or none>
