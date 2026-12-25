---
id: "FEAT.131"
kind: "feature"
status: "done"
priority: "P2"
area: "assets/creatures"
legacy_id: "FEAT.131"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.131 — Body variants: cubs and orc/troll proportions on shared Tripo bodies
## Request

The user, 2026-10-28, on the proportions tool: "This could work very well on trolls and orcs, i bet. They are in
general very different according to the lore", then "Build the proportions option for trolls, orcs and may be some
animals (cubs, small baby-animals)". The option was built (d244135b9); making and pinning the variants was set for
later: "Later, file a ticket".

## Goal and scope

Young animals and the different kinds of orcs and trolls get bodies of their own shape, made from the Tripo bodies
already installed, with no new Tripo credits: `tools/images/tripo_install.py variant SOURCE.glb NAME --proportions
PRESET` (tools/blender/reproportion.py), then `pin NAME MOB ... [--size S]`, with `--recolour` or a pin's tint where a
colour helps too (docs/references/tripo-pictures-2026-10-27.md, steps 5 and 6).

First set (to be confirmed by renders):

- Cubs (`cub`, pinned with `--size` about 0.45-0.6): wolf cub from Grey_Lupus, boar cub from Wild_Sus, grizzly cub
  from the Tripo bear, the reddish fawn from Dama_Fallow, young colt and young filly from Chestnut_Riding_Steed (or
  Shaggy_Equus for the hinny), young rat from Great_Rattus.
- Orcs: the orc soldier and other cave orcs as `snaga` from Ork_Sentry or Ohurk_Uai_Grunt (the orc soldier draws the
  parked Meshy orc warrior today); uruks (renegade, black, animated uruk, the uruks of the Morgundul and
  Uruk-moragog) as `uruk` from Grimed_Renegade.
- Trolls: brutish forest troll and large mean-looking troll as `brute` from Mossy_Forest_Hulk (they draw parked
  bodies today); the young and vicious olog-hai as `olog` from Armoured_Stonehide; the infant troll as `child` from
  Young_Stonehide.

Names keep clear of the archetype pool words (the tool refuses them: "Wolf_Pup" holds "wolf"). The parked player
bodies that lose a mob this way go on to another fitting mob, as with the old orc scout body (data/races.json notes).

## Acceptance

- Each variant is a separate `assets/creatures/tripo/NAME_Tripo.glb` with the source's rig; a beast keeps its own
  clips and walks on its feet (root keys scaled with the legs).
- Each is looked at in front and side renders beside its source before it is pinned; armour and cloth stretch with
  the bones, so a variant that reads badly is dropped, not pinned.
- Pins in data/mobs/mobs.json; asset provenance; the creatures pack pushed and data/store.json recorded on the branch.

## Validation

Renders on arch (front and side beside the source; a mid-walk frame for each beast), then
`tools/quick_gate.sh creatures_smoke room_mobs_smoke notables_smoke animation_smoke` on arch.

## Decisions and evidence

- The tool: tools/blender/reproportion.py (presets snaga, uruk, brute, olog, child, cub); tried on arch 2026-10-28 on
  the orc sentry (snaga), the mossy forest troll (brute) and the grey wolf (cub: 12 clips kept, walks on its paws).
  The mesh is baked from the evaluated mesh: `modifier_apply` in a background run left the meshes unchanged.
- The orc and troll kinds by the lore: snaga and cave orcs small, stooped, long-armed; uruks tall, straight-limbed;
  trolls with small heads on massive shoulders and huge hands; olog-hai taller and more upright.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: none yet
Implemented: nothing; the tools are on main (d244135b9 proportions, 76c796b30 pin looks and recolour)
Validation: none
Next action: make the cub variants and render them beside their sources on arch
Blockers / unverified: none
Proposed TODO / changelog text: "Body variants from installed Tripo bodies: cubs and foals, snaga and uruk orcs,
troll brutes and the olog-hai, each its own shape on the same rig."

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
