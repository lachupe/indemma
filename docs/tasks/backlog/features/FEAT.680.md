---
id: "FEAT.680"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.680 — Beorning shapeshifting: man turns bear and back, with a transition animation
## Goal and scope

Request: the user, 2026-12-19: "About beornings - we need support for shape shifting. I.e. man turns bear and then bear turns back man. Animation for shapeshifting ..."
Outcome: a Beorning player (and a Beorning mob when MUME shows one changing) is drawn as the man or woman body, changes into the bear body when MUME says the form changed, and back, with a short transition animation instead of a pop.
Depends on: FEAT.661 (the Beorning man and woman bodies pb38, pb39; the bear pb21 is data/races.json `form_bear`, one bear for both sexes, the Quaternius wolf's twelve clips), L.0's open question (does the bear form change GMCP Char.StatusVars race/subrace, and what does MUME print), MMapper/protocol for any new data (wired end to end, ADR on new MMapper data).
Constraints: the form is read from MUME, never guessed; the portrait follows the form (each sex keeps its bear portrait); no per-body special cases in the retarget (the bear uses its own quadruped clips).

Fact and owner: the body a player draws (assets/ui/avatars/index.json `body`, data/races.json `form_bear`); look up the writer with `tools/facts.py who` before adding one.

## Acceptance

- The MUME lines and GMCP fields of turning bear and back, from a log or a live test (tell the user before and after a live test with Idwar), recorded with their source.
- The player's body swaps to form_bear and back on those signals; the HUD portrait follows; mobs too if MUME shows them.
- A transition: a short blend (for example the man crouching, a dust or shadow burst, the bear rising; or a Tripo text-to-motion clip, priced first) the user approves from an off-screen capture.
- Tests: a rule test that a Beorning profile has both bodies and that the swap keeps position and facing.

## Validation

Off-screen captures of the change both ways in the animation lab or a demo room; the protocol decode test for the new signal.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find how MUME reports the bear form (logs, MUME help 'beorning', L.0); after FEAT.661 installs pb38/pb39
Blockers / unverified: the protocol signal for the form
