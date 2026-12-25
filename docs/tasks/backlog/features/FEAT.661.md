---
id: "FEAT.661"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "walk, cast and punch lab captures play facing forward with no twist and the head turns clean"}
topic_plan: "self"
fast_check: "tools/blender/facing.py at install"
deep_check: "animation lab captures on the test machine"
implementers: ["Tripo player model regeneration", "bbcfe8b8-ab60-40a9-9f3a-90e70c5e5d35"]
landed: "bbbea378de1a 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
- The user, 2026-12-19: "Lets start with just a few models. Lets to a half elf and lets redo one of the worst models we have right now, with the worst ratio. Lets redo the default man model". So: pb04 (worst span 0.748), pb02 (Man_Caster_Male, the first human man the profile picks), and a new half-elf woman thief (pb36; half-elves had no portrait or body). Pictures: "use the openapi key from arch" (OpenAI image API, gpt-image-2 high), four views per body for Studio's Smart Mesh multi-view slots.
- Arm span (2026-12-19): prompt words alone gave 0.72 (square) and 0.79-0.84 (wide 1536x1024); a grey mannequin pose guide passed as an extra reference picture fixed it once the guide overshoots (span 1.10, arms 5 degrees below level): all three fronts pass model_frames.py check. Side and back views drawn each from the front alone. Inputs: <storage>/topics/bodies-1219/tripo-input/ (README with the Studio settings), script <storage>/topics/bodies-1219/views.py; selection sheet of all 37 portraits for the user's keep/redo/new/drop: claude.ai artifact "Player bodies: keep, redo or replace".
- The user's selection, 2026-12-19 (from the sheet): KEEP 4 (Schu, the bear pb21/pb22, orc--warrior--male--03); REDO 32 (every other pb except pb13); DROP 1: pb13 elf--defensive-warrior--female--02 (Lórien elf woman; its portrait leaves the index, no replacement); ADD NEW: half-elf man, half-elf woman (pb36, done), Beorning in man form man, Beorning in man form woman, Rohir man. New codes pb36-pb40.
- Pictures for the whole selection done 2026-12-19: 37 bodies x four views in <storage>/topics/bodies-1219/tripo-input/ (also the edit machine's Indemma folder tripo-input/), contact sheets sheet-1..7.jpg, README with the Studio settings. Batch: batch.py + jobs.json (build-matched pose guides human/dwarf/hobbit/orc/troll; the dwarf guide eased to span 1.10 after pb16 came out ape-armed). Fixes by eye: pb16 front redrawn, pb19/pb20 side views redrawn as strict profiles, pb10 views retried past false safety blocks. pb13's portrait is to leave assets/ui/avatars/index.json in the install branch.
- Proportion check, 2026-12-19: the user asked whether the pictures were checked ("We need perfect images this time"). Measured: only 14 of 37 sets inside build bands (span human 0.97-1.06, hobbit 0.97-1.04, orc 1.00-1.12, dwarf 1.02-1.12, troll 1.02-1.20; views within 3% of the front's height, feet within 0.02); 18 over-long arms from the overshooting guide, 3 short. The user: "Add this as a must have criteria to the image prompt": perfect.py adds a per-build PROPORTIONS block (span band, arm and leg lengths, heads tall, where hanging fingertips fall) to every front and view prompt, and redraws in a closed loop (guide rescaled by the miss, up to 4 tries). Then the user: "Let us try tripo multimodal mode in combination with openAI's multiview first. Don't go full and all in." The full loop was stopped; trial on three passing sets: pb03 (human), pb20 (hobbit), pb23 (orc), tripo-input/_trial. Pose: the pictures are near-T (arms 5 degrees below level), not the shallow A-pose of 2026-12-17; the trial's animation look decides.
- 2026-12-19, later: the user: "we need all fingers shown!! One of the reasons we do this - we need proper skeletons with fingers!" and "So go for A post, with arms visible and open." The near-T trial set had palms down (fingers edge-on, merged) and was dropped. A-pose trial (arms 30 degrees down, palms to the viewer, five fanned fingers, mannequin guide with drawn hands, arm measured along its length): hands right on all three; arms drawn short (0.34-0.40 of the height against 0.44) even with a guide at 0.65; pb03 passed at 0.40, pb20 and pb23 failed 4 tries. The user installed the Tripo Studio MCP; session "Tripo Studio MCP trial: one player body" makes pb03 from <storage>/topics/bodies-1219/apose (copy in the edit machine's tripo-input/_mcp-trial/pb03-apose). The user: "Make sure to adjust the skills (or add new one)": branch docs/body-pictures-skill-1219 @ d2a5e6f080 handed to the coordinator (new skill indemma-body-pictures; MCP steps in indemma-tripo-bodies).
- Tripo Studio MCP trial result (2026-12-19): pb03 from the four A-pose views, Smart Mesh Nexus v2 quad face_limit 12000, 4K, delight, rig biped spec mixamo, FBX zip blender 4096: 24,056 triangles, 65 bones with 40 finger bones (Thumb/Index/Middle/Ring/Pinky 1-4 per hand); the mesh has five separate fingers per hand; the model's arm measures 0.40 of its height at 27 degrees, the same as its picture (Tripo copies the picture's proportions faithfully). About 2 minutes of compute; credits not readable through the MCP. Files: tripo-input/_mcp-trial/ (notes.md with task ids) and <storage>/topics/bodies-1219/mcp/. Not installed; skin weights not yet tried in animation. Open: the A-pose picture's arm length (0.40 against 0.44).
- Batch of 5 (2026-12-19; the user: "Do a batch of 5 models next. First fix arms legs ratio, then generate images and then use MCP. Run checks on every step. Make sure we like everything. After getting the model - test the skeleton in blender. See if finders legs etc all fit and head is at the right place. Remember the casting issue?"): pb02, pb04, pb36, pb16, pb23. Findings, in order:
  - Arm length: palms-forward hands make gpt-image-2 drop and shorten the arms at every pose angle (30, 20 and even 5 degrees: width 0.73-0.94). Working method, two steps: (1) draw the front near-level with the hands as they come, width in the build band by the measured loop (perfect.py); (2) an edit that changes ONLY the hands to palms forward, five fanned fingers (handedit/twostep.py), which keeps the width (all five in band). The sentence "the fingertips come close to the left and right edges of the wide picture" in the old pose text forced over-long arms (dwarf 1.2-1.5); removed, pb16 passed at once (1.044). A cloak that hangs from the arms is fixed by a cloak-only edit (pb36).
  - Skeleton test (skeltest.py, Blender): joints inside the mesh at expected heights, finger tips 100% on their own bones, head vertices pulled by non-head bones (the FIX.917 casting class; limit 1%), posed renders. pb03: 0.35%, clean. The old in-game Man_Caster_Male_Tripo (Mixamo rig): 21%. pb23 (Mixamo rig): 4.3% with a ghost head on a head turn: re-rig asked.
  - Motion in the game: animation lab captures (tools/animation_lab.gd --capture under xvfb, a throwaway worktree mume3d-bodytest on the test machine). The MCP FBX faces +X: finish with --turn -90. With the Mixamo-spec rig the clips play with twisted wrists, splayed fingers and weak arms next to the old Tripo-rig body; applying palms-down hands as the rest pose (restfix.py) helps the walk only. The user: "The motions you tested with cmp.png - they look bad :(" (that sheet was single bones turned by hand; real clips now). Next: spec=tripo rigs for the batch and pb03, compared clip by clip.
- Rig spec (2026-12-19): the MCP's tripo_rig_model spec decides the bone names. spec=mixamo (65 bones, 40 finger) is converted by the game (MIXAMO_BONES) and played the clips poorly in the lab; spec=tripo (78 bones: BoneRoot, Hip, L_Upperarm, twist and share bones, 3 finger bones per finger) is not in retargeted_body.gd's table at all. The old bodies that animate well are rig v3.0 spec=unreal (61 bones, the library's own Unreal-mannequin names: SOURCE_BONES). Use spec=unreal for every body; re-rigs asked for pb03 and the batch.
- Root cause of the twisted animations (2026-12-19; the user: "Investigate this, before we invest into switching all models. Why is the animation so twisted? ... may it be that some other is used in this case? Be careful"): not the library (both bodies played the game library's Walk, UAL1), not the A-pose, not the palms, not the rig spec. The MCP's FBX, through fbx_to_glb.py, faces -X; I finished it with meshy_finish.py --turn -90 (the install notes' value for Tripo Studio GLBs facing +X), so the body rested facing backwards and match_rest() swung every limb about 180 degrees to the library's direction. Finished with --turn 90, both the Mixamo and the Unreal rig play walk, cast and punch like the old body (lab sheets in <storage>/topics/bodies-1219/labcap/cmp6-*.jpg). Left: in the walk the hands stay a little open (the fingers rest fanned from the open-hand pictures). Check the facing per download (toe and nose direction) before the turn; never assume the sign.
- Batches of 5 and 10 done (2026-12-19; the user: "Keep Mixamo, make another batch of about 10 models, check them carefuly, including animations. Wire all. Place new models (if there are new) in prolife selector, wire them."): 15 bodies installed on feat/player-bodies-1219 @ 17c67e9ba7 (PLEASE LAND sent): pb02, pb04, pb11, pb14, pb15, pb16, pb19, pb20, pb23, pb31 remade; new pb36-pb40 (half-elf woman and man, Beorning man and woman, Rohir man) with portraits in the picker. Each passed facing and feet (tools/blender/facing.py), the skeleton test, and walk/cast/punch in the animation lab beside the body it replaced. Two meshes rigged badly and were made again (pb23 head weights, pb36 toe bones behind the ankles): Tripo rigs a mesh the same way every time. Left open: the trolls (pb33, pb34: arms 1.3-1.6 whatever the guide), the remaining REDO bodies (pb01, pb03, pb05-pb10, pb12, pb17, pb18, pb24-pb30, pb32-pb35), the walk's slightly open hands (fingers rest fanned), the head-weight count's false alarms on long hair and hoods. Tripo credits: not readable through the MCP; see the Studio history.
- Batch 11 (2026-12-19; the user: "Start now"): 9 bodies on feat/player-bodies-2-1219 @ 56e03bad30 (PLEASE LAND sent; the first branch landed): pb01, pb03, pb05, pb06, pb08, pb10, pb17, pb18, pb32 remade, each through facing, the skeleton test and walk/cast/punch in the lab. pb06 (left finger tips) and pb10 (left hand bone on the right side) passed on a fresh model. pb12 failed the facing check on two models from the same pictures and walks backwards with twisted arms when forced in (test only, undone): new pictures next time. pb24 (uruk-hai) missed the arm band on 8 fronts (always too long): waits with the trolls for an arms-only edit. Install needs intake first: install picks only zips the plan names (one wrong install of the October zips, undone). Left: pb07, pb09, pb12, pb24-pb30, pb33-pb35.
- Batch 12 (2026-12-20; the user: "From the bodies we picked today in the morning - is that the ones still left? Lets finish them", "Do all at once everywhere"): 11 bodies on feat/player-bodies-3-1220 @ fc6dfb3681 (PLEASE LAND sent; batch 11 landed): pb09, pb12, pb24-pb28, pb30, pb33-pb35. The OpenAI picture credit ran out mid-batch (about $90 of monthly credit); Meshy is kept for models (the user). Views came from the user's ChatGPT turnaround sheets (one per body, cut at the gaps, upscaled in Tripo) or from Tripo's tripo_generate_multiview_images on an in-band front (1024 px). pb12 passes the facing check now that its pictures have no quiver. pb07 and pb29, built from Tripo's 1024 views, lost face detail (sealed lips, slit eyes) and wait for better pictures: FEAT.687 on the media track. All 32 REDO bodies of the morning pick are remade except pb07 and pb29.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: fc6dfb3681 (feat/player-bodies-3-1220)
Implemented: the census and the pilot's steps (no body made yet)
Validation: none
Next action (2026-12-19): the user makes the 37 bodies in Studio from tripo-input/; when the user says "pb04 is in", install it with tools/images/tripo_install.py (skill indemma-tripo-bodies: 4K master to
keep/, tiers 1K/2K/4K, no arm stretching), check the arm span (at least 0.92) and the finger bones, show one sheet; then the other 11
Blockers / unverified: the credits per Tripo body (image to model with texture and rig) to measure on the first job

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
