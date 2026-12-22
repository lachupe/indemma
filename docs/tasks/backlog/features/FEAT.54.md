---
id: "FEAT.54"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.54"
owner: "unassigned"
closed: "2026-10-16"
---

# FEAT.54 — The Grey Havens' gulf: walkable sea and deep sea apart, blue, with waves

The user, 2026-10-16: "Do we have shader & waves & blue tint to the gulf in grey havens already? If not, tackle this."
Then, of River Lhun #104394 with the world's water west of it (a screenshot, before this work): "Just for check. This is
not enough (before your work). There is no way to tell, where a person can go and where cannot. I need deep blue water
to the west of this room (and all similar rooms), with strong waves".

## Goal and scope

Checked first: the waves were there (5.13's first part, `sea_waves()`, landed the same day), the tint was not (the sea
one grey, 3e4f57, in three constants); the sea round the Grey Havens' instance (InstanceSurround) was a still, glossy
plain material. After the user's second message the goal is two seas that read apart:

- a room of the sea (can be swum, sailed, entered): SeaLevel.SEA_COLOUR 3d5a6b, a muted slate blue, calm swell;
- the water where no room stands (cannot be entered): SeaLevel.DEEP_SEA_COLOUR 2f5372, a deeper, more saturated blue of
  the same hue, strong waves (longer, faster swells, light moved about three times as much, more and fuller caps).

This supersedes FIX.112's "one sea, no line" at a room's open side: the room's edge on the deep sea is now meant to
show. Owned paths: tools/found_gd/ground/sea_level.gd, src/world/{map_terrain,instance_surround,world_terrain}.gd (their sea colours),
src/world/shaders/{water.gdshaderinc (sea_waves() strength, SEA_CAP, SEA_CALM/SEA_STRONG), terrain_body.gdshaderinc,
world_terrain.gdshader (new deep_sea_color), water_surface.gdshader (open_sea sheet), sea_surround.gdshader (new)},
data/render/warm_kinds.json, tests/sea_colour_smoke.gd (new), tests/instance_sea_smoke.gd. Not the land bake, heights or
skirts (another machine's).

## Acceptance

- Rooms of the sea (the gulf's rooms, River Lhun 104394 among them) are the lighter muted blue with a calm swell.
- The world's lakes (Evendim, Rhûn, ...) keep their old grey with a calm swell (sea_mask).
- The world's sea beyond them and the sea round an instance (the Havens' harbour, sea_surround.gdshader) are deep blue
  with strong waves and caps, matt as the rooms' sea; no darker to the eye than the old grey (readability).
- What is not the sea is as it was: rivers and lakes in rooms (river branch, river_color), shallows, the sea_ring blends,
  quays, the marsh's wet ground in the world (water_color stays 3e4f57), the sheet over a room under a river or lake.
- water_surface.gdshader has `open_sea` (default 0) for a see-through floor of a room of the sea (MAPEDIT.6's Shallow
  Gulf over the Sunken Wreck): the room sea's colour and calm waves, its see-through alpha unchanged.
- Forward+ and Compatibility compile.

## Validation

tests/sea_colour_smoke.gd (new, 37 checks with --map; the Gulf's 104383, 104381, 104394 take the room colour, the
Brandywine 3054 is no room of the sea); tests/instance_sea_smoke.gd (the Havens' sheet in the sea's shader, a kind
the shipped warm-up list has: data/render/warm_kinds.json f 31); tests/shader_compile_smoke.gd headless and under
xvfb in forward_plus and gl_compatibility (27 shaders, ok); tools/quick_gate.sh (log in the shared notes folder).
The look needs the user's eyes (docs/revision.md FEAT.54).

## Decisions and evidence

- The edge between a room of the sea and the deep sea is the room's cell edge (the room's ground ends there; its
  sea_share ignores a cell with no room). It is a straight line where it is the edge of where one can go; if the user
  wants it wandering, that is a follow-up in terrain_body's sea_share.
- The world's classes texture has one water class for the sea and the lakes, and height can't tell them apart (Evendim's
  flats and Rhûn lie near sea level). The coordinator, 2026-10-16: deep-sea lakes are a regression. So
  tools/sea_mask.py derives data/world/sea_mask.bin from classes.bin: 255 on water joined to the world box's edge
  through water (four ways, never crossing rivers), 0 elsewhere. WorldSurface loads it and world_terrain.gdshader's
  world_sea_mask draws a lake in its old grey (water_color 3e4f57) with a calm swell. sea_mask.json keeps
  classes.bin's sha256, and sea_colour_smoke fails while the mask is stale: rerun the tool after every rebake. The mask
  is not part of the bake and nothing in the bake changed.
- How strong "strong" is (shade +-0.12, caps up to 0.7) is a first value for the user's look.

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: branch claude/gulf-sea-waves (the handoff message names the SHA)
Implemented: the two seas, the world's lakes apart by the sea's mask (tools/sea_mask.py), the instance sea's shader
and warm-up kind, the open_sea sheet over the Shallow Gulf (done: merged with MAPEDIT.6), two smokes.
Validation: see Validation.
Next action: the user looks (docs/revision.md FEAT.54). After any rebake: python3 tools/sea_mask.py.
Blockers / unverified: the look (no rendered round asked).
Proposed TODO / changelog text: FEAT.54: water one can enter and water one cannot now read apart. Rooms of the sea are a
muted slate blue (3d5a6b, was grey 3e4f57) with a calm swell; the sea where no room stands, in the world and round the
Grey Havens' instance, is a deep blue (2f5372) with strong waves and caps; the world's lakes keep their grey with a
calm swell. Unverified: the look.

### 2026-10-16 the user's look

The user: "WORKS, the ship, the underground instance and the gulf." Done.
