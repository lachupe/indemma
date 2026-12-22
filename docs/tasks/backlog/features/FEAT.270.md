---
id: "FEAT.270"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.513"
closed: "2026-12-21"
---

# FEAT.270 — Fresh corpses: a killed mob or player lies as its own model in its death pose
## Goal and scope

The user, 2026-11-13: "fresh corpses should be just simply 'dead' models of the actually killed mobs or players. We have the death
animation." A corpse MUME puts in a room after a kill ("The corpse of the hungry warg is lying here.", "The corpse of Xyz is lying
here.") is drawn as the killed body's own model in its death pose: the figure that played its death clip (body_actions.gd "die",
body_fade.gd for bodies with no death clip: rolled onto the side) stays lying where it fell, as the corpse item; a corpse first seen
on entering a room is drawn the same, its body chosen by the corpse's name (the mob's model, as the room's mobs pick theirs; a player's
as that player's figure). Replaces the item view's generic shape for these corpses (object_view.gd "corpse": a capsule and a ball).

Not this ticket: lasting bodies the room's words describe ("half rotten corpse hanging", "skeleton of humanoid"): those are props
(rules.json TODO Y.13; the Meshy pieces corpse_lying_human, skeleton_lying_humanoid, carcass_animal, feat/corpse-models 2026-11-13).

Expected paths: src/runtime/bodies (entity_view.gd, body_actions.gd, body_fade.gd, object_view.gd), src/runtime/session/room_contents.gd,
the mob model lookup (data/mobs).

## Acceptance

- A mob killed in sight lies on in its death pose as its corpse; no swap to a generic shape when the corpse line arrives.
- A corpse seen on entering a room shows the killed mob's (or player's) model in its last death frame, or rolled onto its side when it
  has no death clip; a corpse whose body cannot be named keeps today's shape.
- The corpse can still be looked in, opened and looted as now (ContainerView), and goes when MUME removes it (decay, taken).
- Rules test: a corpse body is never drawn standing, and never as a live figure (no idle clip, no nameplate as a mob).

## Validation

`tools/quick_gate.sh`; a client capture of a kill and of a room entered with a corpse lying in it.

## Decisions and evidence

- 2026-11-13: the corpse study (storage-notes/kit-models-2026-11-12/corpse-models-list.md) found about 260 "corpse of <mob>" phrases
  (goblins, orcs, trolls, wargs, spiders, rats, giants), mostly slain-mob contents; the coordinator kept this code out of the
  corpse-models branch.

## Handoff / resume

Updated: 2026-11-13
Commit: docs/fresh-corpse-idea
Implemented: nothing; idea filed
Validation: none
Next action: when the user picks it: find where the corpse content line and the dying figure meet (room_contents.gd, entity_view.gd)
Blockers / unverified: whether every creature pack has a death clip (body_fade.gd covers those without)

## Superseded 2026-12-21 by FEAT.513

One corpse feature. Audit 2026-12-21, reviewed by Fable.
