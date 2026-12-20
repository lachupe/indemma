---
id: "FEAT.682"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Models generator procedural model replacement"
verification: {"visual": "the capture rooms show the models, no boxes, cones or capsules"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "spider_comfort_smoke"
implementers: ["159b905a-063f-431f-a5ec-0fb8f01f11b7", "Models generator procedural model replacement"]
stage: "handed-over"
branch: "models/ruins-props-1219"
worktree: "mume3d-ruins-1219"
stage_note: "re-requested 2026-12-20 20:40: package win1300-1220 failed (resume 19:40), FEAT.682 fell out of the queue; same tip 7b9df0e9a1"
assignment: {"session": "159b905a-063f-431f-a5ec-0fb8f01f11b7", "name": "Models generator procedural model replacement", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-ruins-1219", "branch": "models/ruins-props-1219", "started": "2026-12-19T22:09:22Z"}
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
