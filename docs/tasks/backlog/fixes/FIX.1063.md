---
id: "FIX.1063"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7bce7eeeb8d4 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
- 2026-12-11, worker read: the light does follow in every case. One owner, MapLighting.carry(), called every frame from map_explorer.gd with the figure's position; the Lantern omni is world-space, never re-parented, nothing else writes it. What differs at night is its strength: MapLighting.lantern_need() takes MUME's prompt light symbol alone (FIX.844 slice 2, the user's word 2026-12-03): `o` 0, `)` 0.25, `!` 1.0. A character with no light in a dark room (`o`) gets no pool by that rule; the moon gives a faint one (visible in the picture). "lib" may also mean the position tracking in the dark (FEAT.414). No code changed; the user's word is needed on which one.

- 2026-12-11, the user's answer (asked what "lib" meant): "laptop fixed this, ask coordinator or the laptop directly." The laptop
  channel holds it: the character stays behind as a "ghost" in partly lit rooms (MUME sends name and exits but no id or description,
  canSee true), because indemma-libs mumesync Sync.cpp:116 rejected the right room (report <storage>/tmp/ghost-study/REPORT.md).
  The picture's translucent blue figure is that ghost; the light was a misreading. Fixed by the laptop's two branches,
  indemma-libs fix/dim-room-sync @ 13a5524 and mume3d fix/dim-room-sync-client @ f45c5a5b5b (facts row body.sync_room). This ticket
  closes when they land.

## Handoff / resume

Updated: 2026-12-11
Commit: see git log
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing; read only
Validation: code read only, no run
Next action: ask the user whether "lib" is the light (then: should a symbol-`o` night room still show a faint personal pool, reversing FIX.844 slice 2) or the position tracking in the dark (FEAT.414)
Blockers / unverified: the meaning of "lib"

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (7bce7eeeb8 2026-12-11 FIX.1063 closes with the dim-room position sync); not re-verified by picture.
