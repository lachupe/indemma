---
id: "FEAT.687"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "walk, cast and punch lab captures play facing forward with no twist and the head turns clean"}
topic_plan: "self"
fast_check: "tools/blender/facing.py at install"
deep_check: "animation lab captures on the test machine"
implementers: ["Tripo player model regeneration", "bbcfe8b8-ab60-40a9-9f3a-90e70c5e5d35"]
landed: "9cc4eee0c801 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.687 — Remake the player bodies whose Tripo models came out faulty from low-resolution views (pb07 sealed lips and twisting face, pb29 slit eyes)
## Goal and scope

Request: the user, 2026-12-20, on the skeleton test renders of batch 12: "Latest screenshot seems like he has no eye, is it so?" (pb29); "the upper mage seems to have his lips tied together. Also his face twists a lot on one of the screenshots" (pb07); then "Probably we need better images, could that be? I guess throw out the most faulty ones. Keep the okayish. Write a ticket to replace them. Add it to the new media track (align with models generator session)".
Outcome: new Tripo bodies for the player bodies dropped from FEAT.661 batch 12 for a faulty face, made from better pictures, installed and checked like the rest of FEAT.661:
- pb07 numenorean-mage-scout-male-02: no lips (beard and moustache run into a sealed mouth); on a head turn the cheek and jaw smear sideways (about 250 face vertices weighted to the shoulders).
- pb29 orc-shaman-female-02: eyes are dark blurred slits under the brow, reading as missing; the tusks of the picture are gone.
Until then both keep the bodies they had before (Black_Numenorean_Caster_Scout_Male_Tripo, Orc_Caster_Female_Tripo); the faulty models are not installed.
Depends on: FEAT.661 (the method and checks), a picture source (OpenAI API credit out until the monthly reset; Meshy credits are kept for models, the user 2026-12-20: "No, save meshy for normal models").
Constraints: skills indemma-body-pictures and indemma-tripo-bodies; Mixamo rig (FEAT.661 decision); a bad model means a fresh model, never a re-rig.

Fact and owner: none (assets and data/players/body-plan.json through tools/player_bodies.py).

## Acceptance

- pb07 and pb29 each have a new body whose face matches its picture: lips that part, both eyes open and readable, pb29's tusks; the head turns without the face smearing (skeleton test head-turn render).
- Each passes the FEAT.661 checks: facing (tools/blender/facing.py), skeleton test, walk/cast/punch in the animation lab, arm span in its race's band.

## Validation

Off-screen: the FEAT.661 install checks and lab captures on the test machine; quick_gate and handover_check before hand-over.

## Decisions and evidence

- Cause (2026-12-20): both came from Tripo's own front-to-views step (tripo_generate_multiview_images), which returns 1024 px views on white; the models from them lost the face detail. Bodies whose views came from 1536 px OpenAI pictures, or from ChatGPT sheets upscaled before modelling, kept their faces. Enlarging Tripo's 1024 views adds no lost detail, so the fix is better pictures: a front and views at full resolution (OpenAI after the credit reset, or a ChatGPT turnaround sheet with the prompt in <storage>/topics/bodies-1219, cut at the gaps and upscaled before modelling).
- Kept as okay from the same route (the user: "Keep the okayish"): pb09, pb12, pb30. Recheck them when the pictures are redone if their faces look soft in play.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: when a picture source is there, a full-resolution front and views for pb07 and pb29, then Tripo, install and the FEAT.661 checks
Blockers / unverified: no picture source until the OpenAI credit resets or the user makes ChatGPT sheets

## Repaints, 2026-12-22

pb29 remade with tusks and repainted at 8K from a sharper front (branch claude/pb29-tusks-37d0ab @ 9630b934b5). The user then said "Repaint all 30" and, relayed, "Yes, two first": pb04 and pb34 are on feat/repaint-trial-1222 @ d546d0bf15 with repaired eyes in the pictures' colours ("Match the pictures"); 28 more are painted and held back in <storage>/topics/bodies-1219/repaint-1222/ (eyes/zip and waiting-28). Left for the user: install the 28 or not (pb26 and pb30 have cracked, scaly skin), and new head pictures for pb19 and pb36-pb40. Still open for all: Godot import, lab clips, face capture in game light, store push with data/store.json. Notes: keep/tripo-studio/player-bodies/notes-repaint-2026-12-22.md and notes-eyes-2026-12-22.md.

## Repaints, 2026-12-22

2026-12-23: the user: "I think new player faces should be installed, they were improved". All 30 repainted bodies are installed on feat/repaint-trial-1222 @ cc0e04e69d (texture only, review LAND), pb29 with tusks; it lands with the joint branch feat/tripo-batch-g. Files: keep/tripo-studio/player-bodies/installed-1223/. Still open: Godot import, lab clips, a look at the faces in game light, store push; new head pictures for pb19 and pb36-pb40.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
