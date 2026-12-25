---
id: "FEAT.304"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.304 — A better city gate model: a gatehouse that sits in the ring line and reads solid from the play camera
## Goal and scope

A city gate that works in every walled town of the ring (bake/city_ring.py), in place of the opening alone that every gate but Tharbad's north
has since 2026-11-17. The user (2026-11-17, on Tharbad's south gate picture): "Just get rid of the gate for south gate. And get rid of the gate
for any other city that fails. We need a better gate or something. If it works for the N gate - thats about enough."

Why the gatehouse failed (m1115bb's shots, FIX.540): the 12k Tharbad_Gate_Tower is deep and wide; standing over the gate room it is drawn
see-through whenever the body stands in that room (the play camera's wall fading: it stands between the camera and the body), it stood half a
cell behind the ring's line, its foot is narrower than its battlements so paving showed past it, and at a shore it stood in the water.

Model request: `building:town-gate-ring` in docs/model-requests.md.

## Acceptance

- The gate stands in the ring's line, its flanks meeting the ring modules (Town_Wall_Stone_Module, 6 units high) with no gap at the foot.
- Shallow (about a module's depth, not a room): the body in the gate room stands inside the town of it, and the gate is not faded over them.
- Reads solid from the play camera from inside and outside, at Tharbad south 11602, Fornost 3855/3902 and the other gates of the ring.
- Never in the water (a gate into water stays an opening).

## Validation

Land preview with captures of the gate rooms and the rooms outside them (play and wide); the screenshot check.

## Decisions and evidence

- 2026-11-17: gatehouse kept only at Tharbad north (city_ring.GATEHOUSE_KEPT); elsewhere the opening with the wall up to it (fix/towns-shots).
- Pictures: storage/ticket-shots/1117-m1115bb/towns (11602-play, 3855-play, 3902-playE).

## Handoff / resume

Updated: 2026-11-17
Next action: the model request's prompt and the user's yes on its cost.
Blockers / unverified: the model.

## Carried from FIX.540 (2026-12-11)

The user's acceptance of 2026-11-17 on FIX.540: "I wanted at least tbad north one, but none of the gates has it". The check for this ticket includes Tharbad north 11215: its gatehouse (kept by `GATEHOUSE_KEPT`) must be visible and solid in the picture check, whatever the new model does for the other gates.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
