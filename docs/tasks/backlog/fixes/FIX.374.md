---
id: "FIX.374"
kind: "fix"
status: "done"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.374 — Durin's Chimney model drawn at farmhouses, a forge and a cottage south of Bree (MAPEDIT.386, 389, 399, 422)
## Goal and scope

A Durin's Chimney shaft/model appears at ordinary rooms with a chimney: the Forge 119485 (199,-145), Field before a House 11285, By the Neglected Cottage 12077, The Old Tower Street 11541 in Tharbad. Likely a prop or feature chosen from the word 'chimney' in room text, matching the Moria landmark. Fix at the source: the landmark is placed only at its named rooms; a house chimney is part of the house model or a plain prop.

From the in-game requests MAPEDIT.386, MAPEDIT.389, MAPEDIT.399, MAPEDIT.422 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- No Durin's Chimney shaft outside Moria's Chimney rooms; a contract test forbids the landmark outside its named rooms.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

## Closed (2026-12-17)

Already fixed at the source (old-bugs pass, batch 4, against origin/main de7b45025a). The tower of Durin's Chimney is the prop kind
`chimney_tower`, kept to its region: data/props/rules.json `kinds.chimney_tower.regions` is `["moria"]`, and
`bake/props/decide.py` `Baker.cap()` drops any item of a kind outside its rules' `regions` before counting (drop reason
"not in its regions"), whatever reading or word put it there (the user, 2026-11-07: Durin's Chimney "may only show up in moria").
Rule test on made-up data: tests/test_props_bake.py `Regions` (a room reading "an ash-covered chimney" with a `chimney_tower`
item: baked in Moria, dropped in Dunland and in no region; every region-kept kind names its regions), 2 passed today. The shaft
and its tower (src/runtime/world/chimney_shaft.gd) are built only from the found layer's hand shaft, never from words. The four
rooms of MAPEDIT.386, 389, 399 and 422 keep their own visual acceptance.
