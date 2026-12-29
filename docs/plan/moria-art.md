# Moria art guide

Status. This guide applies now to Moria work. It has no final approval. The user sees the reference in point 9 before any broader rebuild.

One people built Moria, and one profile family shows it. Dwarven work is massive, straight and seems cut from the mountain itself. The eye runs from a broad
foot, up two narrow flutes and across three stepped corbels into a stone rib. That line must read with every lamp, statue and ornament removed. Variety
comes from space, depth, proportion, carved detail and damage. Emblems stay few.

Room words come first. References are Tolkien, the Jackson films, fan art and games, and Rings of Power is excluded
([0075](../adr/0075-tolkien-sources-not-rings-of-power.md)). Sizes are in world units, one unit to a metre. Profile sizes and roughness are study targets until the
dwarven kit plate has been tried in the game. A size or finish marked **proposed** is a target that nothing yet shows the game can hold. **Supported** means the
present code can draw it, as read in the code and not yet tried on screen.

## 1. Stones

Moria has few rocks. Colour lives inside the stone as dark and pale crystals, mottling and long streaks. A block or slab gets its own colour only where
the room's words ask for it (point 2).

| Stone | Look | Use | Polish (proposed roughness) |
|---|---|---|---|
| Grey granite | neutral grey with clear grey quartz, off-white feldspar and sparse black grains | the body of the mountain, walls, piers, ribs, roads | dressed and softly polished, 0.45 |
| Dark gabbro | dark green-grey body with pale crystal laths | feet, plinths, recess backs, great thresholds | polished, 0.35 |
| White veined marble | translucent pale body with a few branching smoke-grey veins | ceremonial stairs and places whose words name it | polished, 0.40 |

The colour and grain reference is [polished-stone.png](https://github.com/lachupe/indemma-knowledge/blob/f92d4b1/proposals/dwarven-architecture-2026-12-29/polished-stone.png)
in `lachupe/indemma-knowledge`, path `proposals/dwarven-architecture-2026-12-29/polished-stone.png`, revision `f92d4b1`. It shows gabbro on the left, granite in the middle and marble on the
right, each about 1.5 wide. It is a colour reference only. Its lighting is painted in, so it is not a texture to repeat.

The stone itself stays neutral. Warmth comes from the lamp and leaves with it.

A named stone overrides the table, as with the slate road and the finer wall facing of 37399.

At the game camera a centimetre crystal disappears. Lay clouds and streaks 0.3 to 2 across over the fine grain, with no visible repeat over 24.
Polish gives a broad soft highlight that moves across a face as the carried light moves. Reflections stay soft and highlights stay wide. No highlight is painted into the colour.

**What can be drawn today.** The polish figures are proposed. The hewn surface kinds in `palette_pbr` force roughness to 0.68 to 0.88. The plain surface kind accepts a
lower value but pulls dark stone toward 0.60, so dark gabbro asked at 0.35 comes out near 0.46. The full table needs either a polished surface kind in the shader, with its own review, or the
reference stage's own material. A colour plate alone will not shine.

## 2. Worked and natural

Each room is a hall or a cavern on its whole description and terrain
([0456](../adr/0456-each-moria-room-is-a-dwarven-hall-or-a-cavern-by-its-whole-description.md)). Worked stone is hewn, dressed and polished mountain
([0589](../adr/0589-moria-is-hewn-and-polished-stone-square-tiles-only-where-a-room-names.md)). Unless a room's words say otherwise, this overrides every jointed wall, slab floor and block course in the dwarven kit,
its concept pictures and the earlier floor rules [0074](../adr/0074-dwarven-floors-grand-and-common.md) and [0186](../adr/0186-dwarven-halls-take-floors-pillars-and-ceilings-by-hall-kind.md).

| Surface | Worked | Natural |
|---|---|---|
| Wall | one continuous face, no joints, tool grain visible close by | broken faces and ledges |
| Floor and road | continuous hewn rock, worn along the walking line | uneven rock, safe footing |
| Stair | solid steps cut from one mass | rough cut steps or slope |
| Pier and vault | cut from the same mass, ribs seated on piers | rock crown rising into black |

A joint may show only where a separate piece really exists, such as a moved slab, a door leaf or a fallen block. A break shows a rough broken face.

Tiles, slabs and masonry appear only where the room's words name them.

| Room | What its words name | What to build |
|---|---|---|
| 34355 | heavy hexagonal stone slabs of white, black and pink marble, greenish gabbro and other types you do not recognise | one mixed stone in every hexagon, as described below |
| 34360 | very dark stone flecked with green, small light rectangular tiles overhead | that stone on floor and lower wall, the tiles on the ceiling |
| 37193, 37194 | cracked and fallen masonry | jointed masonry, broken |
| 37270 | cobblestones set in mortar, water wear | a cobbled road |
| 34357 | broad marble floor inside the Doors | continuous marble with no grid, leave the north-wall bones against the wall |
| 37303 to 37305 | granite floor tiles | one neutral stone, dull and scuffed in 37303, cracked and pitted in 37304, local blood staining in 37305 |
| 37356 | a hexagonal floor covered by an intricate pattern of black and scarlet stone tiles | that pattern. The words give the floor its hexagon and name no tile shape |
| 37399 | smooth slate road, walls faced with a brighter finer stone | both as named |
| 37819 | purest white marble in great slabs on walls, floor and ceiling | great white slabs |
| 37824 | red, black and white marble tiles in a hexagonal pattern | a pattern of whole red, black and white tiles, partly under silt |
| 37864 | very large polished slabs of pink and white marble | large pink and white slabs |

Every hexagon on the plaza 34355 holds the same consistent mix of white marble, black marble, pink marble and greenish gabbro inside its stone, as crystals, mottling and streaks. No slab
is a white, black, pink or green slab, and no field of slabs takes a colour of its own. Fine shadow joints show the shape. The whole plaza reads as one floor, with no white avenue. 37824 differs because its words name a pattern of coloured tiles. A tile's shape comes from
words about tiles, never from the shape of the room or floor.

This table is not the full list. Read each room's own words before drawing it.

## 3. Forms

One family serves all worked places.

| Part | Study target |
|---|---|
| Free pier | bearing width W 1.74, shaft 0.82 W (1.43) |
| Wall pier | 0.72 of its wall envelope, ordinary pilaster 1.05 wide |
| Stations | 8 apart, shared by free piers, wall piers and ribs |
| Corner clip | 11 per cent of the smaller shaft side (0.157) |
| Paired flutes | on each exposed face, axes 27.5 per cent of shaft width each side of centre, 0.093 wide, 0.053 deep on the standard shaft |
| End allowance | up to 24 per cent of height, at most 1.25 free and 0.85 against a wall |
| Corbels under a rib | three square courses, 25, 33 and 42 per cent of the allowance from shaft upward, each projecting further |
| Foot | 25 per cent shoulder next to the shaft, 13 per cent narrow recess, 62 per cent solid base |

The rib sits centred on the top corbel with no gap. A rib never lands between piers and a pier never ends in air.

**Kit compatibility.** Keep existing sockets and envelopes. The solid pier foot is 1.8 square and 2.99 high and takes shaft sections of 0.555.
Its clip is deeper than the table's. Use it whole at its own size. New carving follows the table. Leave diamond details off kit parts. Use square tiles and courses only where a room's words name them.

**Heads and frames.** A door or road mouth has a straight deep lintel on two or three square returns, or a stepped soffit that grows out of both piers.
Its depth and its seating must show from the High view. A head across a ramp needs enough depth and support that it cannot pass for a footbridge. Jambs stand outside the walking route, reveals run the full depth and the cutaway never slices a doorway.

**Variation.** Choose among recessed stepped frames, plain flutes and paired chamfer bands. Change their depth and size with the grade of the space. Keep one choice through a bay and change it between
bays, so detail varies across a place.

**Steps.** Square nosing with a small chamfer. The study for 34356 uses a 0.20 riser and a 0.60 tread. Other stairs take their size from their own place.
First and last risers meet the walking surface. The profile continues along stair cheeks and around landings.

**Wall foot and bands.** A low battered foot and one deep shadow under the cornice. An inlay band is cut flush, never raised.

**Guardian base.** A solid stepped plinth of dark stone, wider than the figure, set into a pier recess that widens away from the route.

**Great piers (proposed).** A landmark keeps the profile's proportions and takes a larger bearing width. W grows with the height and the rib span, so a longer rib sits on a broader
pier. Shaft, corner clip, flutes, corbels, end allowance and foot grow by the same factor, including the 1.25 and 0.85 caps on the allowance. What the walker touches or measures himself
against stays at its ordinary size, such as steps, nosings, the wall foot, thresholds, door heads over walking routes and tool grain. Great piers are newly carved to this size. Kit pieces
are never stretched to reach it.

## 4. Ornament

Carving is sparse. Large stone fields stay quiet.

| Ornament | Where | How much |
|---|---|---|
| Guardians | a great decision point or threshold | one matched pair to a mouth |
| Emblem or diamond | one keystone of a significant gate | one |
| Rune panels | where words name them, as on the walls of 34356 | the named walls |
| Inlay, gems, gilt | where words name them | narrow cuts that follow the architecture |
| Bronze | where words name it, as the doors of 37864, and small fittings | small |

Never repeat an emblem along wall tops, capitals, rails or lintels. Plain rooms stay plain, such as the guardroom 34375 and the little ornamented Narrow Way 34346 with its flat faces and right angles.

**Guardians.** They are carved sculpture. Use the sculpted dwarven statues, with a readable helm, face, beard, shoulders, grip and weapon at the High view.
Size a guardian against its opening. A recessed figure may fill 70 to 80 per cent of its niche. On a freestanding landing use the available width, bridge clearance and sightlines. Test the fork at 6.8 metres and the Gate at 8.6 metres before scaling either figure. A pair shares silhouette, grip and weapon weight.

**The window of 34356.** Its place is not agreed. The wall above the Doors of Durin is closed stone, inside and out
([0590](../adr/0590-the-doors-of-durin-have-no-window-above-them.md)).

## 5. Light and dark

The traveller's own light is the main light. Order brightness as own light, then the way on, then danger, then black. Halls and drops fade into plain darkness, with no lit tray edges around them.

Named lamps are drawn, such as the paired lamps of 34347. Dead dwarven lamps stay dark and only glint. Daylight needs a real opening named by the words
([0585](../adr/0585-in-moria-a-window-or-shaft-to-the-outside-gives-daylight-even-in-a-roo.md)). Warm low light brings out flutes and faces. Ramp edges, lintels and pale fractures never outshine the floor underfoot.

## 6. Grades

| Grade | Space | Stone and detail |
|---|---|---|
| Landmark | size from the room's words, crown 30 or more, upper part lost in black, great piers (proposed) | few great forms, guardians at the threshold, detail kept at walking scale |
| Great hall | floor to crown 14 to 20, deep bays, one floor and one ceiling ([0190](../adr/0190-one-hall-has-one-floor-and-one-ceiling-a-painted-ceiling-is-a-smooth-v.md)) | deepest corbels and frames, rare guardians |
| Great road | clear walk 6 to 10, vault 16 to 24 where words allow | strong piers, few large marks, clear direction |
| Small passage | clear walk and height from the words, narrow stays narrow | plain flat faces, clipped corners, little carving |
| Scary stair | narrow, steep, open or broken side, black below | hard step edges, no decoration |
| Natural cave | irregular rock and depth into black | no dwarven profile except real remains |

Room size follows the words and the plan. A change of storey does not set vault height.

A landmark is a place whose words make it one, such as Durin's Gate and its great stair, "two hundred feet wide", or the bridge chasm. The Durin's Gate trial is 64 wide with ribs springing
at 24 and a crown at 44. The user found earlier places not big enough and has not yet said whether the trial's size is right.

At a junction the three ways must differ by floor and opening before any detail is read. Keep the ramp and the level landing clear. The falling road drops into darkness under deep heads. Its
descending cheek edges read by silhouette and its floor is seen to fall before the darkness takes it, so it never reads as a flat black cutout. The rising road climbs in intact paired frames and stepped cheeks.

### Stairs, lanes and intersections in a great chasm or cavern

Use the [vertical hall reference](https://github.com/lachupe/indemma-knowledge/blob/009deb5/proposals/dwarven-architecture-2026-12-29/shaft-reference.png) supplied on 29 December 2026 for both architecture and layout. Start with the space the traveller can see through. From one landing, show the first steps of a curving flight, a lane crossing beyond it and a lower return through the opening. Let the traveller see a destination before reaching it.

In a **chasm**, run lanes along opposing rims. Span the gap where a road crosses and let the piers descend out of sight. In a **cavern**, follow the irregular rock wall with a gallery, carry a stair around an outcrop and let a distant route disappear behind rock before it comes into view again. Keep the natural crown and the open centre legible. A cavern can have a visible floor.

Give every real junction a flat landing shared by the arriving routes. Where one road only passes above another, show clear space between the two decks and keep their edges continuous. Carry a clipped pier through several levels, with a separate stepped shoulder under each crossing and a rib seated above. Use the stone, carving and light of the room. Keep the connections and hazards in the map.

## 7. Ruin and defilement

Draw the whole construction first, then damage it.

**Dwarven work broken.** Fracture along a few oblique planes. Shift the broken part so that the gap and the fall are plain. Expose rough mineral facets paler than the weathered face on every severed face, the outer ones
too, so that none reads as a flat dark lid.
The fallen head or shaft is cut from the same sculpture, matches the stump's width and section, and lies where it would fall, downhill where there is a slope. Show what still carries the roof. Leave a clear way past.

**Orc and troll work.** Hacked faces and inset reliefs, gouges, soot, crude daubs and refuse, low down and within reach. It is rough and unaligned against the straight dwarven lines. Gouges cut into the surface and have visible depth. Heavy force breaks mass and blades leave scars.

A few large readable breaks are better than a field of small debris.

## 8. Never

Where the room's words name tiles, slabs, masonry or their colours, build what they name (point 2). Elsewhere never draw these.

- A square tile grid or a tiled road
- Brick courses or joints on worked walls
- Slabs or blocks each in its own colour
- Repeated diamonds or emblem chains, above all on wall tops
- Bright white bars, pale stripes for steps or thin beams like footbridges
- Guardians built from stacked boxes
- A window above the Doors of Durin
- Ornament that stands in for missing structure
- Any light, crack or shape that hints at a hidden way

## 9. Proof

The dwarven kit session supplies one matched stone reference plate. The Claude Moria session uses that plate for a material study in the game.
Nobody makes a second plate.

The study shows the same corner once in each of the three stones, with pier, flutes, corbels, rib, lintel, floor, step, one guardian face and one matched break.
Use the identical normal High game view, the same figure, hour and lamps for every stone, with the interface hidden. Add one eye-level view to judge the carving.

- **Colour.** Show each stone once under neutral light and once by torch. Granite that stays warm under neutral light fails.
- **Polish.** Move the carried light across one face, as a short sequence from a fixed camera. The highlight must travel with it. A still picture does not prove polish.
- **Pixels.** In the High view (zoom 21, which puts the camera 28.8 away, field of view 40, 1280 by 800) one unit at the figure is about 38 pixels, so a standard flute is about 3.5 pixels wide. The study shows whether it reads
  by its shadow. If it does not, propose wider flutes for the great piers.
- **Support.** State which finish settings the stage used and whether the game's own shader holds them or only the stage's material.

For the floor trial compare continuous grey granite with large fitted granite slabs. Keep the stone, light, framing and wear identical. The slab option is a local study pending a look. Keep the worked walls continuous. The user sees this reference before any broader rebuild. For the western fork, compare the four earlier cameras and one from the junction looking east.
