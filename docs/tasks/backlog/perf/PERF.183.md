---
id: "PERF.183"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "see the ticket's acceptance"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "see the ticket"
deep_check: "the Shaders track's laptop batch"
---

# PERF.183 — House walls: one projection on flat faces, parallax near only, lean and full from one source, age in the mesh, the cutaway as a second material
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "If needed run highest effort levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders, if needed. And then put them all together to be warmed up and precompiled properly!". Agreed between the House kit and the session "Shader" at the user's request (2026-12-22), the Shaders track
writes the change and the House kit reviews the look. Their answer (what the lean version must keep, the accepted looks, the views,
the file names): <storage>/topics/feat-633/review-43/claude-1221/shader-answer.md; the parts' UV branch: goal-4.md section 5 of round 1
in the same folder.
Outcome: house walls cost a few reads a pixel: one projection on flat faces; parallax near only and faded out; a lean and a full
version from one source; shade and age baked into the mesh as CUSTOM0 (they never change after building); house_cutaway as a second
material of the same shader swapped in play instead of an instance uniform, with discard only in the cutaway's version if the audit's
number earns that version; the authored parts read along their own UVs (2 reads instead of 18, grain along the beam). Review
findings H1 (18 array reads a pixel), H3 (instance uniforms on every piece).
Depends on: feat/house-kit-parts-1221 (the House kit's 13:00 package) as the base; PERF.126 (the guarantee: CUSTOM0 is a new vertex
format and the cutaway a swap on a standing piece, so both materials must be declared and warmed on every house format). Touches
house_kit_crown.gd, side_kit_draw.gd, map_roof.gd, which the House kit's second package changes too: send the House kit the SHA before
hand-over to order the two.
house_shade is NOT lab-only (the House kit, 2026-12-22, correcting an earlier search): on feat/house-kit-parts-1221 the game sets it in
house_kit_crown.gd (stand_house, about line 887) and side_kit_draw.gd (about line 909) through HouseKitCrown.shade_of(room), and
fix/kitparts-review-1222 spreads the shades so neighbours differ; house_age is 0.55 for old houses. Both are set only at build, so both
go into CUSTOM0 and must arrive in the picture unchanged.
Constraints: no look change without the House kit's and the user's look; the lean version keeps what shader-answer.md names.

Fact and owner: `tools/facts.py who house_relief` (the House kit's crowns and walls; the shader's look is theirs).

## Acceptance

- Reads a pixel, instructions, compile time and pipelines of the house wall shader before and after (the audit's scripts); GPU time
  in Bree on the laptop and the desktop.
- The views of shader-answer.md before and after, judged by the House kit, then the user.
- Both cutaway materials held on every house format (warm_kinds_smoke); no instance uniform left on house pieces.
- discard timed on the laptop before a third version is made.

## Validation

Fast: house tests (find them), warm_kinds_smoke, shader_compile_smoke. Deep: the laptop batch, the House kit's look.

## Decisions and evidence

- 2026-12-22: agreed by the House kit and the session "Shader" (above). Filed by the Shaders track.

## Window pane edges glow (House kit, 2026-12-22)

house_relief.gdshaderinc, the pane branch (UV2.x < -1.5): outside = step(0.5, dot(n, outer_normal)), so the four thin edges of every pane box count as inside and take the daylight glow. In a solid wall the bars hide them; with the wall faded they are the brightest thing in the room: the pale blue see-through 'shelf' of MAPEDIT.1480 (room 117690, facing south; 84 windows share it). Fix in this ticket, lean and full: only the inner face glows by day, only the outer face by night, the edges never. Proof: the same camera at noon and at midnight with the south wall faded, before and after.
