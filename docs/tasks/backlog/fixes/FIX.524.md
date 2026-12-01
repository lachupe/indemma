---
id: "FIX.524"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 2c4b988e9; BUT stage_note: verification 2026-11-26: failed, se"
---

# FIX.524 — Exits down drawn as black upright squares: Foothills 518's mine shaft
## Goal and scope

The user, 2026-11-15, on Foothills 518 (the Blue Mountains, by the Lhun valley), with a picture: "Another report about exits
down and black squares etc". Picture: `keep/finds/user-pictures/2026-11-15-foothills-518-mine-shaft.webp` (in keep/, beside
the repo). The same night: FIX.523 (Rivendell 8050, a down exit drawn as a bare hole, an up exit as a free wedge).

518's words: "A mine shaft descends into the darkness at your feet. You hear the noise of the Dwarven miners working below."
Exits: north, east, south, down (to 18097 Dwarven Mine). Panel: "Drawn: mine shaft opening as mineworks · mine mouth down ·
gentle slope east · slope west"; "Missing: Dwarven mine down · dense forest east".

What the picture shows: the way down is a flat black square standing UPRIGHT, like a door panel, on a small stone base on the
grass. It is not a shaft in the ground. Nothing shows a hole, a rim, timbering or depth. A small grey slab also lies loose on
the grass east of it.

Class: a down exit into a mine (or any "shaft", "hole", "descends") must be drawn as an opening in the ground, not as a
vertical portal face. The black square looks like a mine mouth's dark plane (the hillside entrance look) used for a room whose
way down is vertical. Fix it where the down way chooses its look, not per room; check every down exit drawn with a vertical
mouth on flat ground.

## Acceptance

- 518's way down is a shaft in the ground at the player's feet: a rimmed (timbered or stone) opening with darkness below,
  flush with the ground, not standing up.
- No down exit anywhere is drawn as an upright dark plane on flat ground (a rule test over the shipped portals: a down way's
  dark face lies horizontal, or it stands in a slope or cliff face that is really there).
- The "dense forest east" stays as the readings say (separate; not in scope unless the same drawer misses it).

## Validation

A rule test for the down-way look; quick_gate. After landing, tools/verify_tickets.py capture of 518 and a few other down
exits (mine shafts, holes, wells), judged against their words.

## Decisions and evidence

Filed from the user's picture only; no diagnosis yet. Look first at which entrance look "mine mouth down" picks and why it
stands upright.

## Handoff / resume

Updated: 2026-11-15
Commit: none
Implemented: nothing
Validation: none
Next action: diagnose the down-way look of 518 on current main
Blockers / unverified: none

Epic: FEAT.272 (exits down and up), 2026-11-17

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 the way down at Foothills 518 is a dark opening flush with the hill, ringed with stones (WayBuilder.throat(): the covered way's opening laid on the land; close eye-level views storage/tmp/cave-all/518-close/sheet.png). From the play camera the flat opening on the steep slope reads as a dark square beside the figure; at eye level it is a hole in the ground. No code change; to shots. Seen beside it, outside this ticket: the reading's mineworks (a wall kind: timbering, ore, a pickaxe) stands as a free timber frame on the open hillside.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Night and top-down only. The way down is still a pure black square in a ring of rocks: no rim depth, timbering or shaft shows, and whether it stands upright or lies flat cannot be told. A loose reddish wooden frame lies on the grass east.

Look at: 518 in daylight from a low side angle: is the black square a hole in the ground? And the wooden frame lying east of it

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.524/518-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.524/518-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.524/518-down.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.524/518-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.524/518-close.png

Capture rooms: 8050, 18097

Track: FEAT.272 (ways up and down, 2026-11-29); fix of the opening itself: FIX.715.
