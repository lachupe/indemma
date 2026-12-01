---
id: "FIX.768"
kind: "fix"
status: "open"
priority: "P2"
area: "presentation/houses"
renamed_from: []
owner: "unassigned"
---

# FIX.768 — A neighbour house room seen from inside draws its house model inside the room's white walls: the house drawn twice (110566, 110630)
## Goal and scope

Seen 2026-12-01 on main after package 3 (s1130l, the elven street houses), pictures storage/cities-icons/after-elven-1201/out
(ae-110566-orbit.png, ae-110630-orbit.png; also in the branch trial, storage/tmp/no-model-fronts/after-elven/h110566-front.png).
The Grey Havens street's house rooms The Wavecrest Tavern 110566 and Well-kept House 110630 stand side by side. Standing in one, its own
house model hides and the room is drawn cut open (correct), but the other is drawn as a closed room with white walls AND its whole
elven house model (roof and all) standing inside those walls: the house is drawn twice, once as the room's shell and once as the model.

Wanted: one drawing per house room. When a house room carries a house model, the model is its outside; a neighbour seen from inside
draws either its model or its room shell, never both (likely the rule that shows a neighbour's shell from inside does not check
for a house model on that room). Find the cause class first (every house-model room next to another house room), not a 110566 fix.

## Acceptance

- From inside 110566 the neighbour 110630 shows its elven house model or its shell, not both; the same from 110630.
- The same holds for every pair of adjacent house-model rooms (a census or a rule test).

## Validation

A smoke on the rule (a house-model room next to the viewed room draws one thing); tools/quick_gate.sh; captures 110566 and
110630 orbit 180 0.9 25.

## Decisions and evidence

- 2026-12-01 the Cities Icons session, from the after-landing pictures. Not designed; a client drawing rule.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: find the rule that draws a neighbour's shell from inside
Blockers / unverified: none
