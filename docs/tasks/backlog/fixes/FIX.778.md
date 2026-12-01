---
id: "FIX.778"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.778 — Cave wall shows a long straight ledge band (Troll Warrens lair 6858)
## Goal and scope

In the Troll Warrens' lair (6858, frame space:the-troll-warrens), a wall shows a long straight horizontal ledge band running the length of
the room: a straight line in nature (the user's rule: nothing natural on a straight line). Owned: bake/cave_shell/mesh.py (the wall
section and ledges, keyed on soft and fine), field.py (the long meander that keeps room sides straight).

## Acceptance

- No wall ledge or band in a cave room runs straight for more than a few metres; ledges follow the wall's wander.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Picture: <storage>/caves/pictures-453-ab1/raw/warrens-6858-eyes-n.png. The Fable review (2026-12-01, <storage>/caves/fable-review-2026-12-01/review.md, W2 and W6)
found the same sources: room sides kept within 0.7-1.3 m over 9.6 m by a 40 m meander, and an earth burrow given a rock wall's curl
and 68 % of its ledges.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: the Caves session, after FEAT.453 step 6 lands
Blockers / unverified: the cause
