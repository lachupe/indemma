---
id: "FEAT.894"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "View the stone tree beside the 1.6 m pedestal lamp and check clearance at the four Felak Khazad stations and the Nordri display."}
topic_plan: "self"
fast_check: "Validate GLB topology, dimensions, materials and triangle counts"
deep_check: "Compare the four avenue placements and the shop against the original and the kit"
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
