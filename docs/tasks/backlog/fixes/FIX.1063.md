---
id: "FIX.1063"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1063 — The player's light does not follow them in the dark
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request 7e7f8e7daee7a50f1a29e63d4ae8b0c0, Cockfighting Grounds 3930), verbatim:
"lib does not follow in the dark still"

Read as: the light round the player ("lib", likely "light") does not follow the character in the dark; "still" says it was seen before. The picture shows the character at night on the cobbles with no light pool round it. Related: FEAT.374 (light sources), FEAT.117 (lighting overhaul), MAPEDIT.1257 (lantern too weak).

Picture: `<keep>/finds/request-pictures/7e7f8e7daee7a50f1a29e63d4ae8b0c0.webp`

Fact and owner: not looked up (the player's light; `tools/facts.py who light`)

## Acceptance

- In the dark the player's light stays on the character as it moves, rooms and teleports included.
- A rule test moves the player across rooms in the dark and checks the light's position follows.

## Validation

quick_gate; the related smoke.

## Decisions and evidence

- 2026-12-11, Bug Fixes session: filed from the user's request (intake).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
