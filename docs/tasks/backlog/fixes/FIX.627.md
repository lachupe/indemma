---
id: "FIX.627"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-25"
---

# FIX.627 — Durin's Tower 38004 draws as a dark box room in a void
## Goal and scope

38004 Durin's Tower on Celebdil draws as a dark box room in a black void; eye-level looks from 38005 also show black walls. Its text: carved from the living rock of Zirakzigil, a small elegant tower. Needs a proper look (an instance with the tower's own walls, or a model) and no void around it.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

Landed s1125a 49cccfe2a (house_inside, ADR 0093). Captures on main after it (2026-11-25): inside, the carved walls and the arched
doorway; but (1) the bake laid square ashlar kit walls on all four sides of 38004 (world_capture --dump-sides: kind stone, drawer bake),
the "seen from inside" kit walls a building model's room gets (side_small.under_model() inside_kit()); (2) from 38005 the tower stood
see-through: WindowRoofs.update_roofs() faded any lid by its box or nearness, and the tower's box spans its snow skirt.
Fixes on fix/pictures-a: the edge bake lists the house_inside rooms (`models_inside`, EdgeTable.inside_models()); side_small gives them
the kind "inside", every side the model's, no kit wall; a house drawn as a model (turf_model) fades only where its surface covers the
character (ModelSight.covers(), as PortalIcon since FIX.624). Plain lids keep the box rule.

Shots check after s1125c FAILED (storage/ticket-shots/2026-11-25-0347/FIX.627): dark view, the tower faded round the player, a dark
box on a grey slab. Causes: (1) the room's `sky: roofed` lit the whole view as indoors (near-black backdrop, weak sun) even at noon;
(2) the box and slab were the hobbit-hole turf apron and worn patch MapRoof.build_turf_model() lays round any house model (dump-near:
Roof_38004/TurfApron, TurfWorn). Fixes: MapLighting.enter() lights a house_inside room as the open sky; no apron round a house_inside
model. The fade from the play camera is the walls' rule (ModelSight: the tower's walls and top stand between the camera above and the
figure inside), kept: without it the figure is hidden.

After s1125c/s1125d (main 45ef2f89a, 2026-11-25): inside 38004 noon light, the carved walls and the doorway with sky, snow field and peak;
no kit walls, no turf apron (dump-near: only the TurfModel at 38004); from 38005 the tower solid (FIX.624's shots pass). Pictures:
storage/ticket-shots/2026-11-25-627-after/ (38004-play, 38004-eyes0, 38005-play).
Leftover for the user: in the play view a pit in the snow horn round the small tower, its dark rock panels showing. The land seat
(land_hand LH.H2, radius 1.0) flattens the whole cell, and the tower is drawn at a one-storey house's size in its middle. Options:
a smaller seat (judged worse by the Coordinator: it brings back the south-side plate red paid for in s1124l) or a model that fills the
cell (tried 2026-11-25: the tower then hid the figure from 38005 and faded there, and inside went darker; not kept). Left for the user's look.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: house_inside rooms get no kit walls; model houses fade only where they cover
Validation: test_side_small (new rule test); captures of 38004, 38005 after the package
Next action: the user's look (pit round the tower, see above)
Blockers / unverified: <explicit, or none>

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> inside 38004 the whole view is dark, the tower model is faded see-through around the player and a dark square box with black walls still surrounds it, standing on a flat grey plate over the peak

Look at: room 38004 play and close views: the tower's own walls around the player, lit, no dark box, no ghosted model, no flat grey slab

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/FIX.627/38004-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.627/38004-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.627/38004-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.627/38004-close.png

## Acceptance 2026-11-25: done

The user's words (tools/accept.py, accept-tower.json):

> durins tower looks ok
