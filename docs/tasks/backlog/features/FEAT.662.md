---
id: "FEAT.662"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.662 — Replace the bad mob and smob models and add the missing ones with new Tripo bodies
## Goal and scope

Request: the user, 2026-12-17: "Second similar ticket - replace bad mobs and smobs models. Add new models where needed." (with "One more ticket, for the very next time - replace broken player models. The ones we created with way too short arms, had to extend them. The ones without the proper fingers in the skeleton. Low poly ones or just not too high poly ones." "Decide - shall we go for 4k textures? 4k and downscale them to 2k?" "I have 25k tripo credit, so we should replace the bad models now, when we have chance.")
Outcome: every mob and smob (special mob) drawn with a bad model gets a new Tripo body, and every mob drawn with a stand-in or another
creature's pool body because none was made for it gets its own where it matters (smobs and the common ones first).
Depends on: FEAT.661 (the same pipeline and checks), FEAT.659 (low-poly models; the old kits' creatures), skill indemma-tripo-bodies,
skill indemma-request-model (reuse first), data/mobs/mobs.json and data/mobs/made_for.json.
Constraints: reuse first; one made-for binding per body (ADR 0254); the picture batch checks before any credit is spent; 4K masters,
mobs shipped at 1024 (big or important ones 2048).

Fact and owner: the model a mob draws (data/mobs/made_for.json, data/creature_catalogue.json pools).

## Acceptance

- A census over data/mobs/mobs.json: each mob's model (made for it, pool body, stand-in, none), its source and quality (low-poly,
  old kit, broken rig, wrong creature), smobs marked; ranked by how often players meet it.
- The bad ones replaced and the missing ones made, in ranked batches with the credits per batch recorded; each bound to its mobs.
- The user looks at each batch on one sheet.

## Low-poly kit bodies still in the game (checked 2026-12-19)

The user, 2026-12-19: "For the next batch after all players: ... We got to remove all lowpoly models. Check if this are really wired, and really references." The ten Quaternius files of data/release/creatures.txt, by the asset census (arch, census.json of 2026-12-16, `tools/asset_census.py why`) and the files that name them:

| File | Drawn in game? | By what |
|---|---|---|
| animals-vol2/Eagle.fbx | yes | data/mobs/zone_models.json, 5 zones (also the black crow's stand-in) |
| animals/Horse.gltf | yes | src/shared/rooms/nature_kit.gd `horse_still` (scenery horse) and notables.json (horse mobs) |
| animals/Horse_White.gltf | yes | notables.json (warhorse, wild horse, pack and trained horses) |
| animals/Husky.gltf | yes | notables.json (every dog: beagle, shepherd's dogs, stray dog) |
| enemies/Spider.glb | yes | notables.json (great dark spider, forest, golden, black widow) and data/demo/smob_proposals.json |
| people/Medieval_Woman.gltf | yes | the catalogue's woman pick (woman, old woman, wife, Rohir girl, ghost of a young woman, ...: data/things/mob/*.json `now`); entity_view.gd hides her sword by name |
| people/Farmer.glb | no | only data/races.json parked lists ("no fitting mob") and data/players/replace-soon.json (a record) |
| people/Traveller_Male.glb | no | only data/races.json parked lists and replace-soon.json (Fardur's old body) |
| people/Traveller_Female.glb | no | listed-only: the catalogue scan offers it in the Mob panel and gallery; no pick reaches it |
| people/Witch.glb | no | listed-only, as Traveller_Female |

So six need new bodies before they go (Eagle, Horse, Horse_White, Husky, Spider, Medieval_Woman); four can leave the release set and the parked lists without a replacement (Farmer, Traveller_Male, Traveller_Female, Witch). Next batch after the player bodies.

## Validation

The census before and after; the rig and clip check per body (skill indemma-rig-and-animate); one sheet per batch.

## Decisions and evidence

- Textures (decided 2026-12-17 by the session the user asked to decide, on the user's own rule of 2026-10-23 in
  tools/meshy/character_tiers.py, FEAT.102): download at 4K and keep the 4K master in keep/ (never the store); the game ships the tiers
  made from it, Low 1024, Medium 2048, High 4096, picked by Graphics > Character textures for player-race bodies; ordinary mobs 1024,
  a big or important mob 2048 at most. So yes, 4K, downscaled: 2K is what most players see, 4K only on the High setting.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the mob model census, ranked, with smobs marked
Blockers / unverified: none

## Note 2026-12-23

Full detail, 2026-12-23 (branch feat/full-detail-animals): the 14 Tripo animals of 2026-10-09 (fish, songbird, mallard, swan, crow, snake, bat, beetle, rabbit, mouse, squirrel, lizard, pig, sheep) had been cut to 800-2,000 triangles and 512 px by us. The user: Yes, restore them. Their whole meshes (about 3,000 triangles) and 1024 px skins are back; skeletons and clips are unchanged. Scripts and sheets: keep/tripo/full-detail-1223.

## Note 2026-12-24

State 2026-12-24 02:10, for whoever continues if the laptop is away. Branches, all pushed, to land in this order: feat/tripo-39-bodies @ 14859c2279 (110 bodies, repainted faces), feat/generated-inventory @ 2ade226c25 (FEAT.746), feat/full-detail-animals @ 3167aede4f (14 animals and the ladybird; review: land). Jobs on arch: gate-tripo-39-bodies-3, gate-generated-inventory, gate-full-detail-animals, looks-new (faces in game light, and speed with the new animals), looks-old (speed with the old ones); logs in storage/jobs, pictures in storage/rented/results. When a gate passes: PLEASE LAND with its line. Next batch plan (39 bodies, about 5,760 credits, not ordered, needs the user's yes): keep/tripo-studio/reports-1223/plan-next.md. Open to the user: MAPEDIT.1316 (unseen mobs as one dim shrouded figure?), five unused creatures into the game (two spiders, raven, swan, slug), delete the original elf and golem downloads.

## Note 2026-12-24

2026-12-24 02:45, replaces the landing order of the note before: ONE branch, feat/full-detail-animals @ f5bc8895cc (store a0520bee), holds the bodies, the faces, the inventory (FEAT.746) and the 14 animals. One gate: job gate-full-detail-animals on arch, after looks-new. Before PLEASE LAND read the speed of looks-new (new animals) against looks-old (old ones).

## Note 2026-12-24

2026-12-24: the user asks to land before the bake. feat/full-detail-animals @ c0884507cf (store 99b2edd0), merged with main 690c33e914; gate next, then PLEASE LAND as no-bake.

## Note 2026-12-24

2026-12-24 03:55: PLEASE LAND feat/full-detail-animals @ b51904bb36, gate --landing PASSED (26 of 26, 29 of 29), no bake, before the bake. Warm list: rebuild only on the rented machine, arch's stale imports miss the new bodies.

## Four bodies ordered 2027-01-01

The user, 2027-01-01, on the young troll's new picture and on own bodies for Thurn, Harry Goatleaf and the lamp-lighter of Bree: "Looks good, make the models with the same tripoAI session, tell it to use meshy agent. And then wire the models". Grinder keeps Grinder_Matriarch_Tripo. Brief with the game's words and the mob keys: <storage>/intake-1230/four-bodies-0101.md.

## Note 2027-01-01

2027-01-01: ten rows added to docs/model-requests.md (branch intake/model-requests-0101): young troll, Thurn, Harry Goatleaf, lamp-lighter (modelled, to install and bind); Eldinor, steward of the Valar, shared innkeeper (wishes); Bree guard, elven gatekeeper, grey-cloaked elven huntsman (pin to existing bodies).
