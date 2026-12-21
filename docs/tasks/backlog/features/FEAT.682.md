---
id: "FEAT.682"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the capture rooms show the models, no boxes, cones or capsules"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "spider_comfort_smoke"
implementers: ["159b905a-063f-431f-a5ec-0fb8f01f11b7", "Models generator procedural model replacement"]
landed: "69b45213aa14 2026-12-20"
stage: "shots"
stage_note: "Verifier \u00b7 visual \u00b7 the capture rooms show the models, no boxes, cones or capsules \u00b7 capture --queue"
---

# FEAT.682 — Procedural pieces replaced by models: stone blocks, crystals, beehives, nests, cocoons, rubble, corpses, ruined walls, burned farmhouse ruin
## Goal and scope

Request: the user, 2026-12-19, after off-screen pictures of the procedural pieces in their rooms (storage/ticket-shots/procedural-pieces-1219,
closeups.jpg; the item names are the session's descriptions of the pictures, the user's verdict is "Replace all following"):
> Replace all following:
> 1. Stone blocks: plain white boxes next to dark blocks. 2. Crystals: silver clusters of spikes all over a cave floor.
> 3. Beehives: yellow cones. 4. Nest: a ring of small round bowls on the floor. 5. Cocoons: white ovals hanging on threads.
> 6. Rubble: a few grey boxes in a heap. 7. Corpse: a brown capsule with a white end lying on the grass.
> 8. Old farm wall: a low wall of stacked rounded stones, like sandbags. 9. Crumbling ruins: a broken hut on a bare square.
> 10. Ruined stone blocks: grey boxes scattered in a ruined hall.
Earlier the same day: "I know i do not like the cones, crystals and this wall out of small stone pieces."; on the wall: "I think thats the ruined masonry wall."

Outcome (branch models/ruins-props-1219, kit ruins-props-1219): stone_blocks, rubble, beehive, nest drawn by models (rules.json pieces);
crystals and cocoons by models through their procedural builds (RoomObjectView.stand_model(), tint by colour words, Spiders as
ladybirds kept); corpse's fallback and corpse containers the existing body/skeleton models; the ruin_wall band the installed
desolation ruin wall models (run, breach) with fallen masonry; the procedural builders deleted. The burned farmhouse ruin is
installed; its house type is FEAT.683.

## Acceptance

- None of the ten looks above is drawn by boxes, spheres or capsules; the builders are gone.
- Pictures of the same rooms after landing show the models.

## Validation

props_smoke, spider_comfort_smoke, the landing gate; off-screen pictures of the views list storage/ticket-shots/procedural-pieces-1219.views.

Capture rooms: 16989, 96004, 10345, 119422, 8156, 120144, 145, 5984, 110034, 17880, 118395, 9016, 18763

## Decisions and evidence

- 2026-12-19, the user (quoted above); pictures and models approved by the user before spend ("Yes, all of it", "Yes, wire them").

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: branch models/ruins-props-1219
Implemented: in progress.
Validation: none yet.
Next action: install, gate, hand over.
Blockers / unverified: none

## Verification hand-off 2026-12-21

Verification captures run as one detached job on the laptop (tools/job.sh verify-682-laptop3: verify_tickets.py capture --local, 61 views, one Godot run). The pictures land in the laptop's storage/ticket-shots/2026-12-21-*/. Next: verify_tickets.py judge on that folder, then apply. The model-generator session is archived; any verifier takes it.
