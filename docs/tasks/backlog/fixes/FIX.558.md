---
id: "FIX.558"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FIX.558 — Third-person camera: free tilt and close zoom (cannot look up a slope, cannot zoom in near the figure)
## Goal and scope

The user, 2026-11-18, after trying the third-person camera ("much better, but feels buggy"):
1. "When you go up slope, in front of you is slope going upwards and the camera is behind you, so at the camera there is a
   slope going downwards. I would expect I can lower the camera to have a view upwards the slope the char is going. But no,
   I can only go about as low as the slope in the front is."
2. "The camera does not allow me to zoom in much closer on the char. It should be possible to zoom in almost to the char and
   rotate around. In this case the angles should also be almost free: the radius of rotation is minimal. But it somehow
   always has a limit you cannot go lower. Like 20 degrees above the border in every direction."

Find every floor on the tilt and the zoom in third person (OrbitRig PITCH_LEAST 0.14 / PITCH_LEAST_COVERED 0.25 in
src/runtime/world/camera_rig.gd, the zoom's least distance, the sight clearing and any ground clearance that lifts the
camera) and replace them with one rule: the camera may go anywhere its own spot is clear (not inside the ground or a
wall); near the figure the tilt is nearly free, including looking up from below the figure's level; on a slope it may look
up the slope. The clearance pushes the camera in, it never lifts the tilt.

3. Added 2026-11-18: "This 'looking lens' that makes things go kaboom, I mean makes things disappear and lets me see the
   character, does not work correctly with the TPS cam." That is the sight clearing: the land's cut along the line of
   sight (WorldTerrain.look(), CameraController.land_cut()), SightLand, and the pieces SightClear leaves out.

## Acceptance

- Walking up a slope, the player can tilt down to look up the slope ahead (the camera low behind the figure).
- Zoom reaches close to the figure (about a body length) and orbits there with an almost free tilt.
- The camera never sits inside the ground or a wall.
- Rule tests on the limits (no fixed least tilt above the local ground in third person); the high view keeps its own.

## Validation

Rule tests, quick_gate, handover_check; the feel is the user's in the game (client only, no bake).

## Decisions and evidence

Causes found (2026-11-18, branch fix/tps-camera-558):
1. Up a slope: the tilt had a fixed floor measured from level, not from the ground (OrbitRig.PITCH_LEAST 0.14, under
   cover 0.25), so the camera could never go below the figure's own level; on the slope behind (falling away) it stood
   high over the ground, looking down onto the slope ahead.
2. Close zoom: the wheel stopped at OrbitRig.CLOSEST (size 8, about 11 units off the figure) in both views, and the
   land moved the low camera in no nearer than ThirdPersonCamera.nearest() (half the distance, 6 at least); where land
   stood behind, it lifted the tilt first ("stop + rise"), so the tilt rose as the camera neared the land.
3. The sight clearing in third person: (a) the land's cut is aimed from the figure's FEET along the line to the eye and
   takes land up to 1.6 under that line; a low line runs just over the ground, so whenever the cut was on it opened the
   plain ground between camera and figure ("kaboom"); (b) it was on often and on/off in turn: while the low camera's
   hold and easing ran (keeps() false) and while walking (the pace's look point off the body), so it flickered;
   (c) it starts only 4-10 units off the figure, so a crest just behind the figure was never cut; (d) the "low rules"
   were chosen by the tilt (pitch < 0.65), not by the view: tilted up in third person the rock pieces of a side were
   avoided again (a lift) and SightClear's leaving-out faded off above 0.55-0.8, so a tree in the line was neither
   avoided nor left out; (e) the low camera's eye was never moved at once when it stood inside the ground (keep_out()
   returned early for it), so it sat in a hill for the hold and the ease.

Fix: one rule in third person (OrbitRig.third, set by CameraController with the view mode): the land moves the camera
in along its own line, never lifts it (OrbitRig.kept() `low`); the eye and line are kept ThirdPersonCamera.CLEAR over
the land, read from FROM off the target; tilt down to ThirdPersonCamera.PITCH_LEAST (under the figure's level); zoom in to
ThirdPersonCamera.CLOSEST (about a body length); an eye in the ground is moved in at once; the player's own turn/tilt/zoom
skips the walking hold. The land's cut in third person aims from the figure's middle, takes only land over the line
(CUT_UNDER) and starts just behind the figure (CUT_FROM, CUT_FULL); SightClear leaves out at every third-person tilt. The
high view keeps its own limits and rules. Deleted: ThirdPersonCamera.low(), nearest(), NEAREST_SHARE, NEAREST_LEAST,
OrbitRig.KEEP_LOW_UNTIL. Note: this replaces the user's "stop + rise" (2026-11-18) in third person with "move in"; the
user should judge it against a cliff behind (118008).

## Handoff / resume

Updated: 2026-11-19 CET
State: fixed on fix/tps-camera-558 (client only, no bake). Rule tests: tests/third_person_camera_smoke.gd (slope,
clear, close, hill, cliff, wheel), tests/landscape_view_rules_smoke.gd (third person moved in, never lifted; SightClear in
full at every third-person tilt); tests/camera_keep_out_smoke.gd sweeps its lowest tilt as third person (all mountain rooms
clear). Captures: storage/cam558/after (7649 looking up the slope, zoomed in to a body length; 7646 under the ledge).
Next action: the user tries third person in the game: tilt down walking up a slope, zoom all the way in and orbit, a
cliff close behind (118008: the camera now comes in, it no longer rises), and whether anything still vanishes wrongly.
