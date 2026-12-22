---
name: indemma-body-pictures
disable-model-invocation: true
description: >-
  Draw the four Tripo multi-view pictures (front, left, right, back) of a player or humanoid body with the OpenAI image
  API, with proportions and five open fingers checked before any Tripo credit. Use for "redo a player body", "pictures
  for Tripo multi-view", "new player character", "A-pose pictures", "check the body pictures", FEAT.661.
---

# Body pictures for Tripo multi-view

Runs: this session; the batch as a job on the test machine (`tools/job.sh start`). Ticket: FEAT.661 (decisions and
measured history there).

Why this skill exists (the user, 2026-12-19): "We need perfect images this time"; "we need all fingers shown!! One of
the reasons we do this - we need proper skeletons with fingers!"; "Add this as a must have criteria to the image
prompt". The 2026-10 bodies were drawn with short arms and stretched afterwards; a picture that is not right is never
fixed after the model.

## Route and key

- OpenAI image API, model `gpt-image-2`, quality `high`, the edit endpoint (`/v1/images/edits`, reference pictures as
  `image[]`). Key: the test machine's `openapi_api_platform.key` in the user's settings folder (bake/shared/paths.py
  user_config); never print it. About 7-9.5k tokens and one minute a picture; three in parallel at most.
- Scripts (to move into `tools/images/` when the method settles): `<storage>/topics/bodies-1219/` `views.py`
  (one call: prompt + reference pictures -> PNG + prompt `.txt` + `usage.jsonl`), `guidesA.py` (mannequin guides),
  `pilotA.py` (front loop, views, hand sheet), `measure.py` (span and view agreement of a folder).
- OpenAI's safety filter sometimes refuses a harmless view (`moderation_blocked`): retry; if it repeats, put "A
  turnaround sheet view of a fully clothed adult ... 3D game character" in front of the prompt.

## The method that works (2026-12-19, batches of 5 and 10)

Two steps, because asking for open palms makes the model drop and shorten the arms at any pose angle:
1. The front with the arms near level and the hands as they come, measured in a loop until the width is in the build's
   band (`perfect.py`: the guide rescaled by the miss). Never write "the fingertips come close to the edges of the
   picture": it forced over-long arms (a dwarf at 1.5).
2. An edit that changes ONLY the hands to palms forward with five fanned fingers (`twostep.py`, `handedit.py`); the
   width is measured again and stays in band. Then the views from that front.
A cloak that spreads under the arms is fixed by a cloak-only edit (`cloakfix2.py`): the cloak hangs from the shoulders
behind the back, open air under the arms. Trolls: the arms come out ape-long whatever the guide (1.3-1.6); open.

## Checks of the model (after Tripo, before installing)

Facing and feet, the skeleton test, then the game's clips (walk, cast, punch) in the animation lab beside the old body
(skill indemma-tripo-bodies, step 9). The Tripo session reports per file; one model at a time is tested and installed.

## The prompt: every front carries these blocks, in this order

1. **Pose** (A-pose, the user 2026-12-19: "go for A pose, with arms visible and open"): one full-body figure, front
   view, head to soles, wide 1536x1024 canvas, 85% of the height, arms straight and full length about 30 degrees below
   the shoulder line with open air between arm and body down to the hand, straight-on long-lens camera, perfectly flat
   light grey background (no gradient, vignette, shadow, floor, props, text).
2. **The character**: "the same individual as the reference portrait (image 1)", the look in words (face, hair, every
   clothing layer with colours), nothing in the hands, no cloak hiding arms or legs, the house look line (muted earthy,
   matte, not cartoonish, not glossy, no glow). For a redo, image 2 is the old picture: "take from it only the clothing
   below the shoulders; never its pose, its short arms or its proportions".
3. **HANDS, A MUST, CHECKED ONE BY ONE**: palms facing the viewer, all five fingers straight and fanned with a gap
   between every finger and between thumb and index finger, thumb up and outward; never a fist, curled or touching
   fingers, an edge-on hand, a hand in a sleeve, or joined-finger gloves. Palms down (the T-pose habit) shows the
   fingers edge-on and merged: refused.
4. **PROPORTIONS, A MUST, CHECKED BY MEASUREMENT**, by build (shoulder to fingertip along the arm, of the height):
   human/elf/half-elf 0.44 (7.5 heads; arm span = height; upper arm 0.19, forearm 0.15, hand 0.11 = the face's length;
   legs half the height); hobbit 0.42 (5.5 heads, adult face); dwarf 0.44 (5.5 heads, hip at 0.45, broad); orc 0.47
   (7 heads, fingertips above the knee); troll 0.50 (fingertips at the knee). Write the numbers, not "realistic".
5. **The guide** (last reference picture): a grey mannequin in the same A-pose with drawn five-finger open hands:
   "copy its pose, arm angle, arm length and open hands exactly, and the figure's size and place; take nothing else".

Views (left, right, back) are drawn from the approved front alone, never view from view: keep everything, change only
the camera; left = the figure facing the picture's LEFT edge, right = facing the RIGHT edge, as Tripo's left and right slots expect (2026-12-20: the old wording put every profile in the wrong slot and Tripo built a second face on the back of the head; 24 bodies remade, FEAT.661), strict 90-degree profile; back =
backs of both hands, fingers fanned; "exactly as tall in the picture as in the reference, feet on the same line, the
arms keep their length"; plus the HANDS and PROPORTIONS blocks again.

## Checks before anything goes to Tripo (all of them, per body)

1. Front, measured: arm along its length inside the build's band (human 0.40-0.47, hobbit 0.39-0.46, dwarf 0.40-0.48,
   orc 0.43-0.51, troll 0.45-0.56) and angle 22-40 degrees; flat background, nothing cut off. A miss redraws with the
   guide's arm rescaled by target/measured, up to 4 tries. For a near-level pose measure the span instead
   (human 0.97-1.06, hobbit 0.97-1.04, orc 1.00-1.12, dwarf 1.02-1.12, troll 1.02-1.20); `model_frames.py`'s 0.92 floor
   is far too lenient for bodies.
2. Views: figure height within 3% of the front's, feet within 0.02 of the picture height of the front's foot line,
   flat background. A miss redraws that view (up to 3).
3. Hand sheet (`hands.jpg`, every hand enlarged): count five separate fingers on each hand in front and back, by eye.
4. Look at the four views at full size (not thumbnails): the same person and clothes, true profiles, nothing extra
   (quiver straps, props), proportions of head and legs. Contact sheets hide errors: the 2026-12-19 thumbnails passed
   18 over-long arms.
5. The head is big and sharp in the front picture: crown to chin at least about 180 px as drawn, eyes, scars and paint
   crisp at full size. The wide canvas leaves about 126 px, and enlarging the picture adds no detail (pb29, 2026-12-22:
   a front with a 179 px head more than doubled the detail in the model's face over the first texture). When the head is
   smaller, draw it apart, large and from the front, and lay it over the front's head, lined up on eyes, mouth and chin.
   Small features that must survive (tusks, teeth) need about 8 px of width, and must agree in the front and both sides.
6. Side views: a figure alike on both sides needs one profile, mirrored for the other (a picture saved, and the pair
   agrees). Anything on one side only (a pouch, a badge, a hanging belt end) needs its own second profile that says it is
   not visible, or the model gets it twice. When the picture service refuses a harmless profile, ask for the other one.
7. No face of a film or of a living person: look at the head of every known character for it (the first Saruman of
   2026-12-22 came out as the actor, though the prompt named nobody), and describe other features until it is gone.

## What went wrong (keep it from happening again)

- Square canvas: arms shrunk to fit (span 0.72). Wide canvas + words alone: 0.79-0.84. A guide whose span equals the
  target is followed about 10% short; a fixed overshooting guide gave 1.2-1.6 for orcs and trolls. Only the measured
  loop per body hits the band.
- In the A-pose the model draws the arm about 0.35-0.40 of the height even with a guide at 0.65 (2026-12-19, open):
  watch the measured arm, never trust the guide.
- The check script crashed once inside a batch and three good fronts were thrown away: when a check errors, keep the
  picture and look.

Then: indemma-tripo-bodies (Studio by hand or the Tripo Studio MCP).
