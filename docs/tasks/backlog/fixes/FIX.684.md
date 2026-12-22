---
id: "FIX.684"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.684 — Room card: a target picked by Tab alone no longer marks its row
## Goal and scope

Since FEAT.366 (landed 41ca47bb5) selection and target are apart: a single click selects (card, details, the room
card's marked row), a double click or Tab sets the target (whom `kill $target` hits). The room card's people list marks
only the selected row, so a target picked by Tab alone, or an opponent taken as target, shows no mark there. Before
FEAT.366 the two were one field and the marked row was always the target too.

Owned: the room card's people rows (src/runtime/hud/info_bar.gd or wherever the row mark is drawn; find it from
`TargetState`). Show the target's row too, distinct from the selection's mark (e.g. the selection a ground, the target
the fight's red edge, as the fight line marks it), both from the one state each.

## Acceptance

- Tab with nothing selected marks the new target's row on the room card.
- A single click on another figure marks that row as selected and keeps the target's own mark on the target's row.
- One figure both selected and targeted shows both marks.

## Validation

`tests/room_card_smoke.gd` (or `tests/selection_target_smoke.gd`) checks the marks from the state; `tools/quick_gate.sh`.

## Decisions and evidence

Found by the worker that verified FEAT.366 (2026-11-28); filed at the coordinator's request. How the two marks look is
open: the user may choose.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

Closed 2026-11-29: the user tried it in the game: "targeting works, tab works".
