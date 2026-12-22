---
id: "FIX.247"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.247"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.247 — Doors through growth (bushes, branches, a hedge, a thicket) drawn as a small bush in a dip of the band

## Request

The user, 2026-10-21: "what is up with the vegetation exits and doors, they are like small bushie in the middle and even
nothing on the sides. This does not look like a door, really."

## Cause

A door of growth (`MapPresentation.door_look()` "growth": 265 of the 380 country doors of the 2026-10-07 census) was
`RoomDoors.hang_growth_leaves()` in a gap of 2.6: two halves of the hedgerow's scrub (`NatureKit.HEDGE_SCRUB`, about
three times as long as high), each held near its own shape (height at most 1.6 times its width's scale). Each half stood
0.73-0.9 tall (room_nodes_probe on 1552, 5174, 105399: boxes 1.28 x 0.73 x 1.5). Around it the band thins and lowers to
0.35 of its height over `RoomBands.BAND_THIN` (3.5) either side of a door's gap (`band_open()`, in GDScript and in the
C++ band body), so the stretch round the door was the lowest of the side: a small bush alone in a dip of the hedge.

## Change (branch `fix/vegetation-doors`)

- `src/runtime/rooms/growth_doorway.gd` (new, `GrowthDoorway`), called from `RoomDoors.build_doorway()` for a door of growth on
  a side with no wall:
  - **Flanks**: two masses of the hedgerow's growth either side of the gap (`GrowthDoorFlanks`, in the side's wall group),
    the inner one a tall gatepost of growth from the gap's edge (`NatureKit.HEDGE_TALL`), the outer one out to 5.4 from
    the gap's middle, over the band's thinned stretch (the wood's pieces where either room is FOREST, bramble pieces where
    the name or the words speak of thorns), 2.3-3.0 deep across the edge into both rooms, in the band's
    shades, on the lowest ground under them and as much taller as the ground rises; the inner ones 3.3 tall, the outer
    2.7 (times the words' height). They stay when the door opens.
  - **Leaf**: two halves that part as before, but masses of the low hedge (`hedge_young`, `hedge_round`, `hedge_mixed`,
    or bramble masses where thorny) about 2.0 tall (at least 1.9, times the words' height), allowed 2.6 times their
    width's scale, in a shade away from the band's: over a man's head but well under the gateposts, so that the gap reads
    between them. At the flanks' height (the first after-captures, `after-v1/`) the shut leaf ran on as one hedge. For a
    door named branches, twigs, boughs, deadwood or sticks (about 50 exits), two heaps of cut branches laid across the
    gap, crossing, with two leaning stakes and a few leafy sprigs.
  - Both rooms' copies are laid out from the same world end of the side and seeded by the edge.
- `MapPresentation.growth_look()`: the style by the door's name (`RoomDoors.door_called()`, the lower-numbered room's
  name where both name it, as the leaf is hung), the height by the words of both rooms near a growth word ("twice as tall
  as a grown man" 1.3, "thinner", "not quite as dense" 0.8), thorns by the words; `origin` (name, words, land) and
  `evidence` (the name and the sentences), kept on the DoorFrame (meta `growth_look`) and shown in the room's dossier
  (`RoomDossier`, "Door <side> growth").
- `RoomDoors.leaf_name()` split into `door_called()` (no built room needed) for the dossier.
- The band itself (`band_open()`) is unchanged: its thinning is in the C++ band body too; the flanks stand over it.

## Rooms (adra.xml, shipped layers)

| Room | Side | Name | Drawn now |
|---|---|---|---|
| Dense Vegetation 1552 | east | branches (into the Dark Grove 2081) | cut branches across the gap |
| Thorny Brush 5174 | north | bushes (onto the Old East Road 99412) | a thorny thicket |
| Thorny Thicket 105399 | east | bushes / tangle (105408) | thicket 1.3 tall: "twice as tall as a grown man" |
| Stygian Depths of Mirkwood 111768 | west | hack bush (112489) | a thorny thicket of the wood |
| Old East Road 3413 / Trail along the Hedge 104185 | south / north | hedge | built from 3413's side, 0.8 tall: "somewhat thinner here" |

## Checks

- `tests/growth_doors_smoke.gd` (map tier): the four rooms above built, their style, height, thorns and evidence, two
  leaves at least 1.9 tall, four flanks at least 2.2 tall, two either side, from the gap's edge out past 4.5, the leaves
  parting when opened and the flanks staying; 104185's words alone (thinner). 77 checks.
- Captures, off screen on the desktop (Forward+, xvfb, `--shipped`), eyes toward the door and an orbit over it, before
  and after: `arch:~/mume/storage/vegdoors-2026-10-21/{before,after}/` (v1552e, v5174n, v105399e, v104185n, v111768w,
  each with `-o` for the orbit); `after-v1/` the first try, the leaf as tall as the flanks.
- Meshy: docs/meshy-generation-list.md entry 26, a barrier of cut branches (today's are bare cylinders: they read, but as
  sticks).

## Not done / not verified

- Not seen in play or in Compatibility; doors open not captured (the smoke holds the swing).
- A side the land holds (`view.surfaced`, the bake's owned cells) has the land's border accents, not the band; the flanks
  are built there too, but none of the rooms above is surfaced.
- A growth door in a stone, box or kit wall, and a growth door in a cave's arch (`hang_arch_leaf()`), are unchanged.
- The readings' door field (`exits.<dir>.door` {look, material}) still does not reach the client; only the name and the
  room's words decide (docs/outdoor-doors.md, order step 2).
- No woven hurdle or gate in a hedge: a gate the words call built is the fence's (`build_fence_doorway()`) or the
  readings' `RoomHedges.build_gate()`, as before.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
