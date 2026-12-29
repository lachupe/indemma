---
id: "FEAT.894"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Models"
verification: {"scenario": "View the stone tree beside the 1.6 m pedestal lamp and check clearance at the four Felak Khazad stations and the Nordri display."}
topic_plan: "self"
fast_check: "Validate GLB topology, dimensions, materials and triangle counts"
deep_check: "Compare the four avenue placements and the shop against the original and the kit"
stage: "handed-over"
branch: "models/894-felak-tree-1229"
worktree: "mume3d-felak894"
stage_note: "Approved four Felak Khazad stone trees and one at Nordri\u2019s Treasure Chest. Bake required. Verified both rooms\u2019 inputs, scene references and all three levels."
assignment: {"session": "01a2bf06-b9d7-7ae2-abd0-0a239a0e2934", "name": "Models", "machine": "archalpha", "worktree": "mume3d-felak894", "branch": "models/894-felak-tree-1229", "started": "2026-12-29T09:43:02Z"}
implementers: ["01a2bf06-b9d7-7ae2-abd0-0a239a0e2934", "Models"]
review: {"reviewer": "felak_review2", "model": "GPT-6", "day": "2026-12-29", "sha": "8153485de525", "verdict": "land", "check": ["test_plant_levels.py"], "source": "storage/stone-tree-felak/review2.md", "topic": {}, "recorded_by": "01a2bf06-b9d7-7ae2-abd0-0a239a0e2934"}
---

# FEAT.894 — Refine the carved jewel trees of Felak Khazad to match the dwarven hall kit
## Goal and scope

The user on 29 December 2026 asked “Check out the dwarven stone trees model. Align with dwrven kit, but i BET we need a better looking, better sized and better textured  STONE TRE”.

Refine the existing prop:bm-stone-jewel-tree from FEAT.285 (docs/model-requests.md) for the four avenue sculptures in Felak Khazad 104031. Assess the second use in Nordri’s Treasure Chest 43 separately. The hall reading in FEAT.844 distinguishes these from structural columns. The model path is bmh_stone_jewel_tree in data/props/imported_pieces.json. The two rooms own their heights through explicit placements in data/overlays/readings.json. Preserve sources and the existing lamps. The first look is a private trial.

## Acceptance

- Render the old and proposed models at the same camera scale with the dwarven pedestal lamp. The new sculpture shows carved stone boughs, recognisable hanging jewels and the stepped and inlaid detailing used in dwarven_hall.gd.
- Check scale against the four hall stations, piers and lamps. Keep the shop display within the room and avoid obscuring the cases.
- Produce a cheaper distant mesh with the same bounds and material. Report triangle counts and any unverified in-game effects.

## Validation

Compare the GLBs and rendered views in storage/stone-tree-felak. Check the placement records at the current main revision.

## Handoff / resume

Review the first visible change with the user before replacing installed files.

## Note 2026-12-29

First look on Dec 29. Private scratch storage/stone-tree-felak/Felak_Khazad_Tree.zip includes the pair, checks and three views plus comparison. 4.2 m at four current hall centres clears the pier plane. Nordri trial 2.8 m at 5.55,2.8 shifts 0.78 m inward. Both levels share one textured surface. 5051 and 1188 triangles, more vertices near than stock. User review of visible changes pending. No game or store edits.

## Note 2026-12-29

User accepted both trials 29 December 2026: “Looks great, land this in both the hall and Nordri’s shop.” Install the approved pair at 4.2 m in Felak Khazad and 2.8 m at (5.55,2.8) in Nordri’s shop.

## Independent review 2026-12-29 · 8153485de525 · felak_review2

- reviewer: felak_review2
- model: GPT-6
- day: 2026-12-29
- sha: 8153485de525
- verdict: land
- check: test_plant_levels.py
- source: storage/stone-tree-felak/review2.md
- recorded_by: 01a2bf06-b9d7-7ae2-abd0-0a239a0e2934
