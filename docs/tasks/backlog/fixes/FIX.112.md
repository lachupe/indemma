---
id: "FIX.112"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.112"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1400-1405"
closed: "2026-11-02"
---

# FIX.112 A room of the sea and the world's sea beside it are two waters on a straight line

## Current triage

Room/world sea visual seam unresolved; unify/fade water appearance, linked MAPEDIT.5 and5.13.

Evidence: ["TODO.md:1400 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1400–1405

- **FIX.112 A room of the sea and the world's sea beside it are two waters on a straight line** (F M · U H · I M · C M)
  *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT5-104386-after.png, MAPEDIT5-110690-after.png); not chased*. Along an
  open_sea side (MAPEDIT.5) the room's water, dark grey-green with pale streaks (terrain.gdshader), ends on the cell's
  line against the world's sea, blue-grey with slow waves (world_terrain.gdshader, `water_color`): the user's "the
  whole west edge should already be open sea" wants one water. A looks matter of the two water shaders (one colour
  and one movement for the sea, or the room's water fading into the world's along a wandering line), with 5.13.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (records only)
Status then: open, with the diagnosis: a look choice between two water shaders, to be checked in both renderers with
pictures; not done unseen.
Cause, read from the shaders: the two waters are made differently.
- A room of the sea (terrain.gdshader through terrain_body.gdshaderinc, the `river` branch, about line 1660): its
  ground colour (MapRoomView COLORS WATER 425154, or water_blend() across its sides) darkened over the deep to
  tint * (0.50, 0.58, 0.61), about #212f33; a swell and chop (flowing()) lifting the light by +-7 %; streaks()
  along the flow with foam on them (the pale streaks); a fresnel mix to the global `water_sky` at a glancing angle;
  lit by the renderer.
- The world's sea (world_terrain.gdshader, about line 586): `water_color` 3e4f57 (WorldTerrain PALETTE) times a
  0.92-1.06 noise (noise_map at world_xz / 23, drifting with TIME * 0.01), lit flat by the land's own slope_light and
  lit_as_rooms(), no streaks, no fresnel.
So along an open_sea side the darker streaked water of the room ends on the cell's line against the lighter, slowly
mottled world sea.
Options: (a) one sea: a room of the sea's water (SeaLevel.open_water() true, or a sea_edge side) drawn with the world
sea's colour and mottle (pass water_color and the same noise texture to terrain.gdshader through a uniform set by
MapTerrain for such rooms), no streaks or foam on still sea; (b) the room's water fading into the world's along a
wandering line near its open_sea sides (edge_wander.gdshaderinc), the world sea showing through; this needs the room's
floor to blend (alpha or a colour lerp to the world's sea colour at the side) and would also need the lighting to agree.
Recommendation: (a), the smaller and cheaper change (no transparency); the lighting difference (renderer-lit room vs the
land's own shade) must then be checked by an off-screen capture at the gulf (104386 west, 110690) in Forward+ and in
Compatibility, as the shader rules ask. It touches terrain_body.gdshaderinc and, for the shared colour, WorldTerrain's
palette: WorldTerrain is off limits tonight; the change and its pictures go to the next shader/looks package.

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

Status then: needs-verification. Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Done, option (a), one sea:
- MapTerrain.set_sea() / sea_look() / sea_code() (src/runtime/rooms/map_terrain.gd, from set_water()): a room of WATER is the
  sea's where the world's baked classes put the sea in its cell (LayoutLand.land_kind().b >= PathRules.SEA) and its
  words are not a river's or a lake's (SeaLevel.sea_words() >= 0), or where a side of it is a hand sea edge
  (MAPEDIT.5: 104390-104392); in an instance, SeaLevel.open_water(). Measured: 31 world rooms, exactly the gulf's
  (104376-104392, 104401, 104402, 110682-110704 but 110684/110685/110714), and three more elsewhere (11647, 99151,
  113503; not looked at). Not
  SeaLevel.open_water() in the world: it took some 30 river rooms beside docks for the sea (The Water, the Anduin...).
- terrain_body.gdshaderinc (river branch): for such a room the deep water is WorldTerrain's water_color with the
  world's slow mottle (noise /23, drifting) and grain (noise /3.1) read at the world position (varying sea_xz); the
  swell's light, the streaks' foam, the ripples' normal and the fresnel sky are off, roughness/specular the ground's,
  so the renderer lights it as lit_as_rooms() lights the world's sea. Where it meets a river, a lake or shallows the
  share is eased between the middles of the four nearest cells from the codes of the eight round the room
  (sea_ring_a/b), the point moved by a noise first: the same function of the point in every room, so it meets itself
  at every side and corner along a wandering line. The noise is WorldTerrain's own texture, handed once as the global
  shader parameter `sea_noise` (project.godot [shader_globals]); the colour MapTerrain.SEA_COLOUR (= water_color).
Pictures: MAPEDIT5-104386-west-before.png against -after.png and -after-compat.png (one water in both renderers);
MAPEDIT5-110690-orbit-*; MAPEDIT2-104386-wide-*; FIX112-104376-mouth-after(-compat).png (the sea easing into the Lhun).
Check: tests/waterfront_smoke.gd (the gulf's rooms are the sea, the rivers are rivers).
Left, not this ticket: the step between the rooms of the sea (-0.60) and the world's sea drawn at -0.90 (FIX.69 item 1),
a thin line along the open sides seen from the sea (MAPEDIT5-104386-east-after.png); River Lhun 104393/104394 keep
their bank west against the world's sea (not on the user's list).
For the user's eye: the gulf from 104386 and 110690, looking west, near and far; the Lhun's mouth from 104376.
Undo: revert the batch commit's hunks in map_terrain.gd (set_sea and its helpers), terrain_body.gdshaderinc (the sea
block), world_terrain.gd (the global's one line) and project.godot (sea_noise); or make sea_look() return false.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
