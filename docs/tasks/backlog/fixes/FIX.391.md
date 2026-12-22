---
id: "FIX.391"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.391 — Moving 66719 out of space:savage-garden refits the patch and adds 2 arrows at 77054/77055 (MAPEDIT.165)
## Goal and scope

Request: MAPEDIT.165 (the user: 15549 to its place below the bridge). Found by batch e4-redhorn.
Rooms: 66719, 15549, the bridge, space:savage-garden patch; new arrows at An Overgrown Stone Well 77054 (west) and Overgrown Castle Yard 77055 (east) (the Ruined Stable group).
Finding: spec tools/place_by_hand/hand_20261107_e4_redhorn_165.json.held (kept out of batch e4) moves 66719 out of space:savage-garden: the river runs under the deck and found refresh holds, but the Savage Garden patch refits and 2 arrows appear (trials 20261107-231656, 20261107-234859). Every arrow is a defect, so the spec stays out until the refit keeps those two ways.
Goal: moving 66719 leaves the patch's other rooms where they are (no refit, arrows stay 0 there), or a hand fix places 77054/77055.

## Acceptance

- The 165 spec applies with no new arrows (arrow census before = after).
- The river runs under the bridge deck of 15549.

## Validation

mapedit_batch remote --trial of the 165 spec; arrow_census; found_refresh --dry-run.

## Decisions and evidence

See MAPEDIT.165 and the batch e4-redhorn note.

## Handoff / resume

Accepted 2026-11-09: the user looked at the gallery's "Fixes to confirm" (room 66719) and said "Gallery looks great".

Landed on main cc637f915 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

Held 2026-11-08 (map-edit coordinator): the spec for this move is kept as tools/place_by_hand/hand_20261107_e4_redhorn_165.json.held, so landing does not apply it (it adds 2 arrows at 77054/77055). Rename it back to .json once this fix lets the room move without new arrows.
