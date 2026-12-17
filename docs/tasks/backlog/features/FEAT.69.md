---
id: "FEAT.69"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.69"
owner: "unassigned"
---

# FEAT.69 — Dragons breathe fire: the breath clip with a fire effect, linked to the dragon's fire wall
Renumbered 2026-10-18: FEAT.64 on height/step4 until main gave FEAT.64 to another task (the 2026-10-14 dressing requests); code comments say FEAT.69 now.

## Goal and scope

The user, 2026-10-18: "we need to add fire breathing and link that to dragons fire wall effect later. Add as todo".

A dragon breathing fire is seen: Mithnaur's Tripo body (assets/creatures/tripo/Mithnaur_Tripo.glb, the stand-in body of
every dragon, data/creature_catalogue.json "dragon") already has the clips FireBreathStart and FireBreath, named in
data/mobs/notables.json as its cast_start / cast_release. Today they play with no fire. Add a fire-breath effect from the
dragon's mouth along its facing while the clip plays, and link it to the dragon's fire wall effect (the wall of fire the
dragon leaves; find its MUME messages and how the client sees it: a combat or room event), so the breath ends in the wall.

Owned paths: src/runtime/bodies/entity_view.gd (clip hooks), the effects code (to find/make), data/mobs/notables.json (clips), the combat
feed (src/runtime/session/combat_feed.gd) for the breath and fire wall messages.

## Acceptance

- A dragon's breath shows fire from its mouth while FireBreath plays, in the demo studio (the cast buttons) and in play
  from the MUME message.
- The fire wall effect follows the breath where the game reports one, and goes when it ends.
- Muted, readable; no flashes for a player who turned flashes off (MapLighting `flashes`).

## Validation

A smoke that plays the breath on the Tripo dragon and checks the effect node appears at the mouth and goes; the demo
studio by eye; Forward+ and Compatibility.

## Decisions and evidence

Not started. The clips exist (notables.json, mithnaur entry). The fire wall's messages and any existing effect are still
to find.

## Handoff / resume

Updated: 2026-10-18 (Europe)
Commit: none
Implemented: nothing yet (task recorded)
Validation: none
Next action: find the MUME messages for a dragon's breath and its fire wall, and whether an effect exists
Blockers / unverified: none
Proposed TODO / changelog text: none yet
