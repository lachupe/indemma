---
id: "FIX.917"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "52cf13dcab06 2026-12-06"
stage: "shots"
prove_by: "head_ties_smoke"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.917 — Casting animation twists the dwarf body's lower face (jaw/beard)
## Goal and scope

The user, 2026-12-05 (playing the published v0.0.1): "Cast animation twists dwarfs lower face :|"

While the casting clip plays on a dwarf body, the lower face (jaw, mouth, beard) is twisted. Likely a retarget
problem: the cast clip carries jaw/head or face bone keys that the dwarf rig maps onto the wrong bone, or a weight
painting of the beard to a bone the clip turns. Find which dwarf bodies (the player body and the dwarf mobs) and which
clips (cast only, or every clip that moves the head) show it, and remove it at the source: in the retarget's bone map
or the clip import, so no clip can drive a face bone the body does not have. Never per-body fixes.

Fact and owner: look up the animation retarget's fact in docs/contracts/facts.json (`tools/facts.py who retarget`).

## Acceptance

- The cast clip on every dwarf body leaves the jaw, mouth and beard in place.
- A check over every installed body and clip: no clip key drives a bone the body maps to the face unless the clip
  was made for that body (a rule test, not a snapshot).

## Validation

Proven by head_ties_smoke (52cf13dcab: every installed body the library animates, 305, through every cast clip of cast_stance_smoke; arch worker, 2026-12-07).
quick_gate; one off-screen picture of a dwarf casting, before and after (a Light job, never during a package).

## Decisions and evidence

None yet. No picture from the user.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: reproduce off screen with the player dwarf body and the cast clip; name the bone that twists
Blockers / unverified: which dwarf body the user played (likely the player character's)
