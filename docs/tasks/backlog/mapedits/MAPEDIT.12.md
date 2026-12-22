---
id: "MAPEDIT.12"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "545-586"
closed: "2026-11-02"
---

# MAPEDIT.12 The camera goes inside the mountain, and from inside the land is an empty shell

## Current triage

Camera ground/mesh collision implemented and tested; remaining instance surroundings, narrow peak sampling and feel need acceptance.

Evidence: ["TODO.md:545 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 545–586

- **MAPEDIT.12 The camera goes inside the mountain, and from inside the land is an empty shell** *the user, 2026-10-05,
  screenshot in The Redhorn Pass (#15259, mume 1505757, 378,-152)*: "Not sure what to do with it, but if you rotate the
  camera "inside" the mountain". Rotating the camera puts it into the slope beside the pass; from there the ground has
  no inside: a flat dark void fills the view under the surface, the pass's trail, snow and rocks hang above it as a thin
  sheet, and cliff pieces stand in the void. Wanted, the user's own call to make: the camera kept out of the land (pulled
  in front of the slope it would pass through, as the occlusion rules keep it in front of walls), or the inside of the
  land drawn as solid rock. Owner: Map soil and occlusion issue.

  **The user, 2026-10-05:** "Keep camera out" (asked: camera kept out of the land, rock drawn inside, or both): the camera
  is pushed out of the land and the mountains (it slides along the slope or moves in towards the character) and never
  sees inside. Owner: Map soil, after FIX.81/82/84 and with FIX.80.
  **Landed 2026-10-08 (2eda9fe2; two faults fixed 3ccd6f69), unseen:** OrbitRig.keep_out() lifts or draws in the camera in front of the drawn ground; description in docs/history/todo-done-2026-10.md.
  tests/camera_keep_out_smoke.gd: at 15259, 15261, 15260 and 15258, turned all the way round at three angles and two
  zooms, the eye over the ground and the line to the body clear in all 576 poses (before: 13-41 of each room's 144 in
  the land, 54-107 with the line through it); Guild Street untouched. Left for the user's eye: how the lift feels while
  turning and walking (it jumps where a cliff comes into the line); rock that is mesh only (RockMass crowns, cliff
  pieces over a floor, trees) is in no height query and is not kept out of; a reading costs about 2 ms (every frame
  while the camera turns, every 0.35 walked).
  **Two holes of it closed 2026-10-08 (branch camera), unseen on a screen:** (1) the rock that is mesh only: at 15261 in
  the DEFAULT view the line to the body, clear of the heights, ran through the rock of the cave beside the pass
  (RockMass's RockCap, 10 from the body), the cliff face under it and the cave's footprint ground, and the picture was
  a rock surface; the same rock was the "crest 47 out" of 15258's known pose. Those meshes are now marked by their
  builders (SightLand: cliff faces, corner masses and lips, RockCap and its stones, FootprintGround, a ledge's rock)
  and the rig asks their own triangles along the line (OrbitRig.rock): lifted over by halving, moved in where the
  steepest angle does not clear them. (2) the points under the line: read once a reading, 1.6 apart at the most out to
  100 (9 apart 47 out before), every third always and the rest wherever the ground is within 6 of the line. The lift
  is eased in (nine tenths in 0.2 s) instead of taken in one frame, a cut takes it at once, and the eye on its way is
  never in the land. tests/camera_keep_out_smoke.gd holds 15 mountain rooms (the pass, the Grey Mountains climb, the
  Misty block) by the heights AND by a search of every drawn mesh's triangles, and 15261 in the three poses of the
  pictures. A reading costs 1.2 to 2.5 ms (1.0 to 2.7 before, the same rooms). **Left:** the user's look at the feel
  of the eased lift; MultiMesh props (boulders, trees) and a cave portal's hill model are not kept out of (they fade,
  or are small); instance surrounds' rock and sea cliffs are not marked; a blade of land under 4.8 wide and over 6
  high beside low ground can still stand unseen between two points; a mesh's triangles are fetched from the renderer
  the first time a line crosses its box (0.34 ms on average, 5.6 ms the first: a hitch not yet seen in play); FIX.80's
  other half (relief BESIDE the line).
  **The two faults (3ccd6f69; local_spaces_smoke was red from the landing):** zoomed far out the 24 points under the
  line stood 29 apart, so a rise of a few units behind the character tilted the camera to its steepest angle in a town
  (the Grey Havens, 1191): the points are now spaced by a share of how far out they are; and the camera's reading
  replaced the land a walk and a click read (`Walker.land`): it reads through `Walker.land_now()`, which keeps
  nothing. tests/camera_keep_out_smoke.gd (map tier) holds both. Left by the fix: far out the points are up to a
  quarter of the distance apart, so a narrow peak far from the character and tall enough to reach the line could be
  missed; and FIX.92.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.12.
Pictures: MAPEDIT.12-15259-low-n, -low-e, -low-s, -low-w, -15259-far-low, -15261-low-w, -15261-play, -116706-low-e, -116706-low-w, -112054-low, -2447-low.
Reading: in every pose asked for at pitch 0.15 round the Redhorn Pass (15259, 15261) and the Narrow Peak (116706) the camera is lifted over the land; no picture shows the inside of the land, a void or a sheet seen from below. Not judgeable from stills: the feel of the eased lift while turning and walking. Seen besides: zoomed out (size 150) the pass's rooms are plates with straight edges against the smooth land, with a dark slit beside them (-15259-far-low); Bag End's surround (2447) a flat plain with a straight seam against the sky.
Status then: kept open (the feel and the unmarked instance-surround rock remain, as the record says). No edit; undo: none.

**2026-10-24 audit:** camera keep-out landed (2eda9fe2, 3ccd6f69, tests/camera_keep_out_smoke.gd); remaining is the user's feel; FEAT.91 packages 2/11 must keep merged meshes SightLand.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
