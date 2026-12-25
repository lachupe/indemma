---
id: "FEAT.682"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the capture rooms show the models, no boxes, cones or capsules"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "spider_comfort_smoke"
landed: "69b45213aa14 2026-12-20"
implementers: ["159b905a-063f-431f-a5ec-0fb8f01f11b7", "98eadd96-ad25-5797-8023-ee0843e66119", "Models generator procedural model replacement", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "0c206bd3a6", "verdict": "land", "check": ["test_side_pieces.py"], "remaining": "item 9 (18763 hut waits FEAT.683); pictures after bake; ruin stubs over 0.4 high are raised to a full wall by side_rise.raised()", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: two of the ten looks are still as the user described them. 9 Crumbling ruins: 18763-close (and 18763-play-north/-south) still show a small broken timber hut on a bare flat green square with low edge stones, the 'broken hut on a bare square' of the request; the burned farmhouse ruin is installed but not drawn (its house type is FEAT.683, still open). 8 Old farm wall: 16989-play-north shows, at the tree line left of centre, a low wall of pale stacked rounded stones like sandbags. The other looks are models: crystals (120144-close), skeps (118395-close), twig nests (110034-close), hanging cocoons (17880-close), rubble heaps (119422-close, 10345-close, 8156-close), body models (145-close, 5984-play-north), the stone block pile (9016-close).

Pictures:
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/16989-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/16989-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/16989-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/16989-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/96004-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/96004-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/96004-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/96004-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/10345-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/10345-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/10345-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/10345-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/119422-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/119422-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/119422-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/119422-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/8156-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/8156-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/8156-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/8156-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/120144-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/120144-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/120144-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/120144-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/145-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/145-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/145-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/145-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/5984-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/5984-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/5984-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/5984-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/110034-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/110034-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/110034-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/110034-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/17880-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/17880-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/17880-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/17880-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/118395-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/118395-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/118395-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/118395-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/9016-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/9016-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/9016-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/9016-close.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/18763-play-north.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/18763-play-south.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/18763-overview.png
- <storage>/verify-queue/deepseek-1224/b22/FEAT.682/18763-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: crystals, beehives, nests, cocoons, rubble, corpses and the stone blocks are models. Still wrong: item 9, 18763 is still a small broken hut on a bare square (the burned farmhouse ruin waits for FEAT.683, open); item 8, 16989-play-north has a low wall of smooth rounded blocks at the tree line that reads as sandbags or stacked logs.

## Note 2026-12-24

2026-12-24 re-fix, branch feat/682-refix-1224 @ 404872c340, pushed, not landed. Item 8 cause: the 16989 wall was still 39 procedural 'block' stones (edge 16886:north|17064:south) from bake/side_pieces/side_stones.py. Change: dry-stone runs and ruin stubs lay the installed wall_broken model, standing ruin stretches the ruin wall models; stone stacking, caps and the unrested pass deleted; tests updated. Client block() stays for field-gate stone posts (side_frame.py). Item 9 NOT fixed: 18763 needs the FEAT.683 house type (Blender model build and bake, not run here). Unrun: all tests, ruff, gate, Godot, bake (needs-bake names 5, 7, 7s, 8f, 8g, 8t; 8* for native changes not from this branch's files), pictures. A picture of 16989 play-north after a bake must show model wall pieces at the tree line, no rounded stacked blocks.

## Independent review 2026-12-25 · 0c206bd3a6 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 0c206bd3a6
- verdict: land
- check: test_side_pieces.py
- remaining: item 9 (18763 hut waits FEAT.683); pictures after bake; ruin stubs over 0.4 high are raised to a full wall by side_rise.raised()
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
