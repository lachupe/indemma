---
id: "FIX.830"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-03"
---

# FIX.830 — Tharbad: the cave under the bridge (11595 N, secret, to 113524) draws no mouth
Superseded by MAPEDIT.1314 (the user's own map request for this room, 2026-11-28): the cause, fix and order moved there.

## Goal and scope

The user (verbatim, 2026-12-03, relayed by the Coordinator): "tharbad - the cave on the water, the river i mean, the one exit north with a secret"

The way 11595:north|113524:south (Under the Bridge to A Dark Tunnel) is in the edges: mouth rock_face, secret, leaf boulder ("a narrow crack in the rocks at the river's edge under the bridge"). The tunnel's shell is baked, but the game draws no mouth. In src/runtime/rooms/cave_mouth.gd, build_cave()'s no_pocket branch draws a knob (stands_unlaid) or a BankMouth (stands_in_water). stands_in_water() refuses 11595 twice, as a room under a bridge (layout.under_bridges()) and as a room in a town's own frame (SETTLEMENTS, "Tharbad's 11595 N: the towns' own work"). The branch then returns, so nothing is drawn. Source: storage/fable-1203-instances/STUDY.md section 3a.

The bug's class: a chain of yes/no tests whose unmatched end draws nothing. Fix it at the source:
- one decision gives every cave way exactly one drawn mouth (inset, knob, bank or hole), with no "nothing" result;
- the bridge, town and footprint tests become placement inputs (the waterline under the deck, the rock clear of roofs), not reasons to skip;
- the boulder leaf in cave_mouth.gd (inset_leaf_of, DoorLeaf pieces) goes under WayObject (way.side_drawn), so the secret is hidden until found and its cover goes once found.

Fact and owner: new: way.cave_mouth (owner: the one mouth decision in cave_mouth.gd), with its drawn_check, unless an existing row covers it. Leaf: way.side_drawn (WayObject).

## Acceptance

- Every cave way in the record draws a mouth: a contract test over the rows, no "nothing" branch left.
- 11595 looking north shows the crack in the rocks at the river's edge under the bridge, shut by its boulder until found, then open.
- 113524 shows its way south.

## Validation

Contract smoke plus quick_gate. Pictures: 11595 looking north, and 113524.

## Decisions and evidence

- Approved by the Coordinator as priced (2026-12-03): one Opus worker, 0.5-1 day, about 0.7 M tokens.
- It starts off main after the doors package (fix/way-object2-794, "doors --alone") lands and after the B2 step 1 worker (FIX.795 mouth) finishes.

## Handoff / resume

Updated: 2026-12-03
Commit: none
Implemented: none
Validation: none
Next action: a worker starts after the doors package lands and B2 step 1 is handed over.
Blockers / unverified: waits for the doors package
