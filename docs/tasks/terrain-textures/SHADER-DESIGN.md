# Grounds as data, not branches: the shader idea and what it buys (note, 2026-10-22)

Not built. A note for the user's decision, beside PLAN.md (which lists the pictures and steps).

## Where we stand

Two shaders draw ground:

- **The land** (`world_terrain.gdshader`, about 1,260 lines with `land_paint.gdshaderinc` and the new
  `mountain_surface.gdshaderinc`): every outdoor ground the surface owns, near and far. What a point is comes from the
  bake's maps (forest, marsh, water and roads, the mountain share, height, slope). Each look is code: grass is a colour
  times noise, a road is ruts drawn by noise, rock is now a texture.
- **The room floors** (`terrain_body.gdshaderinc`, about 2,000 lines, three builds): the rooms the surface does not
  own (built, indoor, caves, tunnels, water, plates). What a room is comes from `terrain_type` (8 values, MOUNTAINS
  sharing 2 with TUNNEL and CAVERN) and `floor_kind`. Each look is a branch; about 60 places test the kind. A floor
  carries its neighbours' looks too, since grounds blend across room edges.

So a "look" today is a piece of shader code, written twice where both paths need it.

## The idea

Split *what a ground looks like* from *how grounds are mixed*.

```
  per ground (data)                         per pixel (one short shader)
  ┌──────────────────────────────┐          ┌─────────────────────────────────────────┐
  │ layer in the texture arrays  │          │ 1. which grounds are here, how much     │
  │ tint, scale, roughness       │  ──────▶ │    (bake maps / room kind + neighbours) │
  │ triplanar? (steep only)      │          │ 2. sample those 2-3 layers only         │
  │ blend sharpness, wetness...  │          │ 3. blend by weight + texture height     │
  └──────────────────────────────┘          │ 4. weather on top: snow, wet, frost     │
   two Texture2DArrays:                     └─────────────────────────────────────────┘
   colour+height, normal+roughness
```

- **All ground pictures in two texture arrays**: one layer per ground (grass, brush, forest floor, scree, rock, cave
  rock, snow, mud, sand, earth trail, gravel, cobbles, flags, planks, tiles, marble ...).
- **A table of grounds** (a small resource or a uniform array): which layer, tint, scale, roughness, whether it is
  drawn triplanar, how sharply it blends.
- **One mixing function in one include**, used by the land and the room floors alike: it finds the two or three
  grounds with weight at this point, samples only those, and blends them by weight and by each texture's height (so
  gravel shows between the grass, not a fade).
- **Weather stays code, on top**: snow, wet, frost and ice are rules (height, slope, facing, curvature), not grounds.
- **Water, lava, waterfalls and ice keep their own shaders**: their look moves and is genuinely different.

## What it improves, and how much

| | Today | With the idea | How much it matters |
|---|---|---|---|
| Adding a ground or swapping a picture | write a branch, in one or both shaders | add a layer + a table row | **large**, if we want many grounds (PLAN.md lists ~17) |
| Land and room floor matching | two copies of each look, drift apart | one function, cannot differ | **medium**: few outdoor rooms have floors now; caves, plates and built ground still do |
| Texture slots (the Compatibility limit, ~16) | one slot per picture; land is near the limit already | 2 slots for all grounds | **large** for Compatibility/web; small for Forward+ |
| Cost per pixel | every branch's code compiled in; texture reads grow with each textured ground | only the 2-3 grounds present are sampled | **medium**: keeps cost flat as grounds are added |
| Tuning a look | edit shader code | edit a table value | **medium**: quick to try, safe |
| The picture itself | — | — | **none by itself**: the gain on screen comes from the textures, which branches could also take |

The honest summary: **the idea does not make anything look better on its own.** The textures do, as the mountain
prototype shows, and for a handful of grounds they can go straight into the existing branches. The idea pays when
we texture most grounds: then adding one stays cheap, the two paths cannot drift apart, the slot limit stops being a
wall, and the cost per pixel stays flat instead of growing with every ground.

## What it does not touch

- The shape (heights, peaks): the bake.
- The blend lines between grounds (the wandering edges): kept, they become the weights.
- Roads' ruts, paving patterns and the other drawn details: kept as code where a picture cannot do them; they can
  sample a layer (cobbles) instead of drawing every stone.

## Cost of doing it

A refactor of two large, tested shaders, best done step by step. Each step keeps the old look until its captures
match, then the old branch is deleted:

1. The arrays, the table and the mixing include, with only rock, scree and snow (the mountain prototype moved in).
2. The land's grounds one at a time: grass, forest floor, marsh, sand, roads.
3. The room floors read the same include; MOUNTAINS gets a kind of its own, apart from caves.
4. Delete the old branches.

Decision for the user: texture a few grounds in the branches now (fast), or build this first and texture through it
(slower start, cheaper from the fifth ground on).
