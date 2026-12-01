---
id: "FIX.707"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.707 — Hand portals with no model: escape-passage 107213 east, jasper-s-tavern 11964 west (entrances_smoke on main)
## Goal and scope

Two hand portals draw no model at their way in: space:escape-passage 107213 east (hand) and space:jasper-s-tavern 11964 west
(hand). entrances_smoke: `Every portal entrance has a model`.

## Acceptance

- Both ways draw their entrance (the hand's model, or the rule's when the hand names none).
- entrances_smoke passes with the row removed from its known list.

## Validation

tools/quick_gate.sh entrances_smoke on a baked world.

## Decisions and evidence

entrances_smoke on origin/main 2026-11-29 and on the s1129j bake: the same two; not from caves/b3-seats. Reported, not failed (BARE_KNOWN_TICKETS) until fixed.

## Handoff / resume

Updated: 2026-11-29 (+01:00)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet (filed).
Validation: none.
Next action: find the cause on main's bake.
Blockers / unverified: none
