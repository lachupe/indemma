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
