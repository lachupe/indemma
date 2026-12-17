---
id: "FEAT.661"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.661 — Replace the broken player bodies with new Tripo bodies: no stretched short arms, finger bones in every rig, enough polygons, 4K masters
## Goal and scope

Request: the user, 2026-12-17: "One more ticket, for the very next time - replace broken player models. The ones we created with way too short arms, had to extend them. The ones without the proper fingers in the skeleton. Low poly ones or just not too high poly ones." "Decide - shall we go for 4k textures? 4k and downscale them to 2k?" "I have 25k tripo credit, so we should replace the bad models now, when we have chance."
Outcome: every player body that is broken is replaced by a new Tripo body: the ones whose arms were too short and were stretched
(tools/blender/stretch_arms.py, FEAT.110), the ones whose rig has no finger bones (Meshy rigs have none, so their hands stay open), and
the low-poly or too-low-poly ones. Now, while 25k Tripo credits are there.
Depends on: FEAT.110 (35 Tripo bodies installed 2026-10-25; the arm finding), skill indemma-tripo-bodies, skill indemma-picture-batches.
Constraints: Tripo bodies with the full rig (finger bones); the prompt asks for the arm span ("fingertip to fingertip as wide as the
figure is tall", FEAT.110) and the picture batch's `proportions` check refuses short arms before any credit is spent; 4K masters in
keep/; no hand-chosen body dropped without its replacement seated.

Fact and owner: the body a race draws (data/races.json, the made-for binding data/mobs/made_for.json).

## Acceptance

- A census of every player body (data/races.json): its source (Tripo, Meshy, old kit), arms stretched or not and the arm span measured,
  finger bones in the rig or not, triangle count, largest texture; the broken ones marked, with a sheet of pictures.
- Each broken body replaced by a new Tripo body from a checked picture: arm span within the brief, finger bones present, closed fingers
  in the idle, triangle count at the player class's level; tiers 1K/2K/4K from a 4K master.
- The replaced bodies leave the release set; the user looks at the new bodies on one sheet.
- The credits each batch spends are recorded here.

## Validation

The census before and after; tools/meshy/character_tiers.py masters; the rig check (finger bones) and the arm-span measurement on every
new body; one picture sheet for the user's look.

## Decisions and evidence

- Textures (decided 2026-12-17 by the session the user asked to decide, on the user's own rule of 2026-10-23 in
  tools/meshy/character_tiers.py, FEAT.102): download at 4K and keep the 4K master in keep/ (never the store); the game ships the tiers
  made from it, Low 1024, Medium 2048, High 4096, picked by Graphics > Character textures for player-race bodies; ordinary mobs 1024,
  a big or important mob 2048 at most. So yes, 4K, downscaled: 2K is what most players see, 4K only on the High setting.
- FEAT.110 (2026-10-25): "Short arms: the models, not the rig": the retarget keeps arm length; the short arms come from the T-pose pictures.
- The user's answers, 2026-12-17: which bodies first: "The 12 worst first"; the Tripo plan: "Pro or higher" (multi-view needs Pro);
  the pose: "Shallow A-pose" (arms about 20 degrees below the shoulder line, hands open, fingers apart); the pictures: "Tripo's own
  image tool" (Image Generation with Nano Banana Pro, then Multi-view Generation from one approved master front view; the user makes
  and checks the master, the four views are checked together before Send to 3D). Antigravity's weekly picture quota was the reason
  against generating the views ourselves.
- Census (2026-12-17): 33 of 36 player bodies had their arms stretched after making; none lacks finger bones; the Tripo bodies are
  10-14k triangles, the parked Meshy bodies (about 3k, no fingers) and 4 Quaternius bodies are the low-poly ones:
  <storage>/topics/bodies-1217/player-bodies-census.md. Multiview research: <storage>/topics/multiview-models-1217/research.md.
- Pilot pb04 (Man_Caster_Female_Tripo, the human woman mage, arm span 0.748, wanted factor 1.526): the steps for Tripo Studio,
  the master prompt and the reference portrait are in <storage>/topics/bodies-1217/pilot/ (tripo-studio-steps-pb04.md).

## Handoff / resume

Updated: 2026-12-18 CET
Commit: none
Implemented: the census and the pilot's steps (no body made yet)
Validation: none
Next action: when the user says "pb04 is in", install it with tools/images/tripo_install.py (skill indemma-tripo-bodies: 4K master to
keep/, tiers 1K/2K/4K, no arm stretching), check the arm span (at least 0.92) and the finger bones, show one sheet; then the other 11
Blockers / unverified: the credits per Tripo body (image to model with texture and rig) to measure on the first job
