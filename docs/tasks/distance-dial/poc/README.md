# The throwaway POC of 2026-11-16

`scale-sheet.patch` is the whole hack (branch `poc/scale-sheet`, never pushed, based on feat/cover-detail 1d5d619eb). Do not
land it. It is kept for two things: the capture driver and the lessons.

## Retaking the pictures
`tools/poc_views.sh TAG OUTDIR view...` (in the patch) wraps `tools/world_capture.gd` in one off-screen run:
each view is `name:room:orbit:yaw:pitch:size` (pitch in radians) or `name:room:eyes:yaw`. Light job, through
`tools/godot_slot.sh`, never while a package runs. The four test places:

| Room | Name | Yaw | Why |
|---|---|---|---|
| 117098 | Old East Road Meets Greenway | 45 | open country, the Bree miniature, woods, far mountains |
| 118097 | Combe Forest | 180 | wood, village houses, walls, a hill close to the camera |
| 7649 | Foothills of the Grey Mountains | 90 | rock, boulder rows, slopes that block the view |
| 7646 | Grey Mountains | 0 | the same, higher |

Views used: `0.7:46` (about today's tilt), `0.35:46`, `0.22:46` (the landscape look), `0.22:22`, `0.16:12` (over the
shoulder), eyes. Note: 0.22 and 0.16 are below the player's limit of 0.25 rad.

## What the pictures showed (img/)
- `bree-junction-today-40deg.jpg` vs `bree-junction-low-13deg.jpg`: the low tilt alone gives the landscape (horizon, the
  miniature, mountains). No code change.
- `bree-junction-shoulder.jpg`, `grey-mountains-shoulder.jpg`: the close low view works in open country and is the one that
  shows peaks in the mountains; `grey-mountains-low-13deg.jpg`: near slopes block the horizon there.
- `combe-low-near-blocked.jpg`: a near tree and a hill fill the frame. The low view needs a rule for what stands between
  camera and figure.
- `bree-junction-low-size06.jpg` (all scenery x0.6) against `bree-junction-low-13deg.jpg`: far woods gain depth; near trees
  look like saplings; the Bree miniature shrank and nearly vanished (wrong: landmarks hold).
- `combe-today-size035-mixed.jpg`, `combe-low-near-size01.jpg`: the hack reached only some draw paths (houses, walls, boulder
  rows, canopy masses stayed big); extra trees sit in square patches because copies ignored the keep-outs; the ground
  texture is soft beside small things.

## Lessons for the real work
1. One global factor is wrong; the gain is in the distance. Hence a dial by distance from the figure.
2. Extra pieces must come from the same placement rules and keep-outs as today's, never from jittered copies.
3. Landmarks and miniatures must not follow the scenery curve.
4. Every draw path must be on the dial or deliberately fixed, or the picture is a mix (see inventory.md).
5. Stills cannot show shimmer; the dial needs a moving capture.
