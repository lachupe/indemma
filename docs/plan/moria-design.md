# Moria | Black depth, dwarven stone, little light

Status: proposal of 28 December 2026. Nothing here is built. Where a line repeats a decision of the user, its record is linked.

Moria should feel like a vast darkness with dwarven work standing in it. You carry a small light. Halls run straight into black, stairs climb out of
sight, and at a few places the floor simply ends. What you see beyond your own light is rare and always means something: a fire, lava, or the sky.

This page collects the proposals on layout, chasms, stairs, light and air. It builds on the plan of 24 December
(`indemma-knowledge/readings/moria-hall-or-cavern-2026-12-24/plan/moria-plan-1224.md`), whose tasks remain, reordered below. The evidence is in
`indemma-knowledge/readings/moria-voids-2026-12-28/`: room lists, the reading, the pictures of the layout.

## What we know

| Fact | Source |
|---|---|
| 1,368 rooms are in the study; 1,366 of them stand on 25 storeys | map data |
| 13 of 1,531 connections join a western half (710 rooms: mines, caves, deep halls) and an eastern half (656 rooms: the city). 8 of the 13 cross Durin's Chimney | map data |
| One storey is 4.6 units high, one room 16 wide. From the lowest floor to the highest is about 7 room widths | map data |
| 1,349 rooms carry the game's dark flag, 16 are lit, 3 have no flag | map data |
| 164 of 266 ways up or down are stairs. 192 level ways change height by more than 1.5 units, 116 of them by more than 4. At 39 of the 192 the words name stairs | map data and room words |
| An independent reading of 411 rooms confirmed 51 of 56 chasm rooms as standing over or beside a drop, and rejected none | reading of 28 December |

No picture was taken and nothing was looked at in the live game for this page.

## Rules that hold

- Exit directions come first, then straight sight lines, then heights from the words, then hall sizes ([0500](../adr/0500-a-layout-keeps-exit-directions-first-and-every-arrow-left-is-a-defect.md)).
- Each room is a dwarven hall or a cavern by its whole description and its terrain ([0456](../adr/0456-each-moria-room-is-a-dwarven-hall-or-a-cavern-by-its-whole-description.md)).
- Huge places grow by their rooms, not by scale ([0479](../adr/0479-a-huge-hall-or-cavern-gets-bigger-rooms-a-scaled-play-zone-only-where.md)).
- Room words win over the books. The books fill silence.
- Nothing secret is hinted at: no light, crack, step or silhouette may show a hidden way or a room the player has not found.
- The room a player falls to their death in is never drawn as a room. The drop is.
- A dark flag means no sunlight, except where the words name a window or shaft to the outside ([0585](../adr/0585-in-moria-a-window-or-shaft-to-the-outside-gives-daylight-even-in-a-roo.md)). Lamps and fires that the
  words name are drawn all the same (the user, 4 October 2026, in `room_lamps.gd`).

## The layout: keep it, mend it

The two halves, the storeys and most straight ways are good and stay. Daylight in the words sits only at the western face, the eastern face and the
top, which fits the plan as it is.

What needs mending: Durin's Chimney (below), the pools of Mahal's Wells (they lie beside their catwalks, not under them), two jumps in the
underground river, and 33 of 120 links between groups of rooms that are bent, too long or too steep. Lurgs' Door is among the worst.

## The open places

A room over a drop is drawn by its role:

| Role | Walls | Floor |
|---|---|---|
| Inside: bridge, pier, stair remnant, catwalk | none | a deck of its own; black on the open sides and below |
| Edge: ledge, brink, road along a wall | rock on one side | runs to a broken or low-walled lip |
| Opening: a hall or tunnel that ends at the drop | keeps its walls, loses that end | stops at the drop |
| Bottom | far walls lost in the dark | water, rock or lava |

| Place | Rooms over or beside the drop | Shape | Air and light |
|---|---:|---|---|
| Durin's Chimney | 20 | one shaft, long from north to south, a stair tower in its middle | warm air rising, a faint warm glow far below |
| The Endless Stair | up to 20 | a round shaft of its own, steps along its wall | still, colourless, black below |
| Roin's Scar | 12 | a canyon with arched roads and ledges | roar of falling water in the west, cold spray near it |
| Lava halls | 10 | platforms over lava | red light from below, smoke under the roof |
| Khoin's Traverse | 8 | a road along the north wall, then a wide bridge | cold, close, no glow |
| Khulakal mine cavern | 7 | a broken road on the cavern's rim | dust, rubble, nothing beyond the light |
| Ventilation shaft | 5 | round, about 30 feet across, ladder and ledges | draught, refuse |
| Mahal's Wells | 4 | narrow catwalks, pools far below | drips, wet stone, one glint of water |
| Durin's Bridge | 2 | the deepest rift, one slender span | cold, silent, no glow at all |
| The Red Eye | 1 | a slab over a chasm of molten rock | the brightest place in Moria |
| The arch on Durin's Way | 1 | a stone arch over a rift | dark |

Four more rooms are unclear: 34388 and 34390 (Roin's Scar), 37419 (Khulakal) and 38266 (Mahal's Wells).

**Depth is drawn larger than the map says.** True heights cannot look deep: all of Moria is only about 7 rooms tall. In the open places the walls
run on, and the dark closes in long before a floor could be seen. Rooms keep their true heights; only what hangs between them is stretched.

**Other levels** show as dim shapes. A crossing the player has walked may appear as itself. Any other is an anonymous ruin, drawn alike everywhere,
so it gives nothing away.

### Durin's Chimney

*Today.* Each level is drawn alone. The tower has one fixed place for all levels and stands beside the bridges, while the words put it in their
middle. Earlier work already draws silhouettes, broken stubs and a faint warm glow from below (MAPEDIT.22), which the user liked.

*Proposal.* Move the whole eastern half 8 rooms further east, on every storey.

- No two rooms then overlap. One gap 4 rooms wide opens at the same place on every level, up to 19 rooms long from north to south.
- The crossings become long bridges with the tower in their middle.
- 7 rooms stand in the gap and need a new place: 37562, 37557, 37085, 37086, 37087, 34424, 34423.
- The two cliffs carry tunnel mouths, corbels, broken stubs and flights that lead nowhere. The silhouettes and the glow stay.
- The tower is a real model with remains of its stair. The broken stair at 37489, whose building the user approved, belongs to it. It is placed on a branch and has never run in the game (FEAT.755).

*Not tested:* bridge decks, heights, hand-placed objects, the look. It moves half of Moria and needs a full bake, so it comes after the smaller trials.

### Durin's Bridge

The deepest place. The words speak of a fall beyond all light, a jagged rock wall and icy water. The books agree that it has a bottom, in cold deep
water below everything the dwarves dug. No other room stands under the bridge for about 9 storeys, over a stretch 20 rooms long.

- A rift from north to south with rough natural walls. The floor of the hall simply ends at it, without a rail.
- No bottom can be seen from the bridge. The black is complete.
- At the very bottom it passes beside the Blackened Hall and ends in water below the lava pools.
- Two places may belong to the same crack, though no text says so: the Fissure (37858 to 37861) and the Dark Lake (37972 to 37974).

### The Endless Stair

*Today.* Each room is a closed cell of rock with five steps that rise 1.2 units, on solid stone. On 14 storeys rooms of other places touch it.
Most of its rooms say that far below, darkness floods the shaft.

*Proposal.* One round shaft with nothing else in it. The steps cling to its wall and the middle is open. Several turns show above and below and fade to
black. Every landing looks alike, so height is felt by counting. Neighbours that touch it move or lose the shared wall's openings. At the top the
air turns cool and the light grey.

## Stairs

The user, 24 December: "we likely need quite some stairs going up and down. Possibly connecting up/down or even just plain NWES exits", and rooms
"on the platforms, on the stair itself" (FEAT.755).

1. Build the 39 level ways whose words name stairs. First Durin's Gate (34356, "two hundred feet wide" in its words) and the First Hall (34065).
2. Where worked stone changes height without a word about it, use dwarven steps. Natural caves keep slopes.
3. A stair is as wide as its words: narrow, plain or broad. Today every flight between two halls has one width.
4. Only the greatest stairs carry rooms on their landings, after one sample has been seen.

## Pieces

| Piece | Have | To make |
|---|---|---|
| Straight stair of step, cheek and newel | on main, no picture yet (FEAT.729) | broad widths, landings |
| Winding stair | one closed model | dwarven wedge steps; steps round an open shaft |
| Stair along a cliff or shaft wall | no | yes |
| Broken stair | model and rules on a branch, never run (FEAT.755) | more broken ends, blocked flights |
| Rail | proposal (FEAT.729) | low parapet, whole and broken; the rusty chain rail of Mahal's Wells (37449) |
| Walkway | straight span and corner | crossing, side arm, wall landing, broken end (FEAT.671, FEAT.760) |
| Long bridge on piers | simple decks | arches, piers, abutments |
| Ledge or gallery on corbels | only as distant shapes | a piece to stand on |
| Chimney tower | rough stacked sections | a proper model |
| Chasm wall | silhouettes in the Chimney; an open shaft with a real bottom in work (FIX.639) | tall rough rock with tunnel mouths |
| Pillars, lamps, statues, reliefs | some | giant pillars that vanish upward; dead lamps, see below |

Stairs, ledges, parapets, walls and piers are built by our own code from dwarven stone, so they fit any height. Bought models are for showpieces: the
tower, the end posts of a grand stair, perhaps one ornate arch.

## What gives light

Almost nothing. That is the point of Moria, and it makes each source worth placing with care.

| Source | Where | Colour and reach | Proposal |
|---|---|---|---|
| **What you carry** | everywhere | lantern and torch warm, staff cool, gem in its own colour | The main light. Near walls and floor read clearly, then a quick fall into black. The user made it stronger and farther on 30 December, for play: strength 3.4, falloff 0 (FIX.2415) |
| **Daylight** | rooms with a window or shaft to the outside, at the eastern face, the western face and the top ([list](#daylight)) | cold blue grey from high shafts; warm in the east in the early morning | Visible shafts of light on dust. They follow the hour and the weather. The strongest contrast in Moria |
| **Fires and torches of those who live there** | orcs, trolls and the Royal Deeps: about 25 rooms | orange, unsteady, smoky, short | A fire means danger ahead. Its glow may show at an open doorway before the fire does, never past a door or a hidden way |
| **Lava** | Halls of Fire, the Red Eye, the Forge Caves: 26 rooms speak of it | deep red, from below, wide and slow | Light the undersides of bridges, platforms and roofs. Faces are lit from beneath |
| **Strange lights** | the red arches (37512), a soft blue light in the lava hall (96685), a hard white one beside it (96943) | as each text says | One hand-made light each. Nowhere else |
| **Dead dwarven lamps** | the Gathering Halls, Durin's Way, the Bronze Hall and others | none | They stay dark. Crystal and metal glint as your light passes. They tell what was lost |
| **Crystal, gold and polished stone** | veins and crystal rooms | reflection only | A sparkle that moves with your light |
| **Fungus** | 17 rooms name fungus, moss or lichen, and none says that it glows | none | No glow |

Sources that the words name but the game does not draw yet: the braziers at the Great Throne (37989), the dish of flame in the Throne Room (37990), the
furnace in the Soot-filled Smithy (96481) and the burning fissures of the Gigantic Cavern (38155).

**The faint light everywhere.** The game adds a weak grey fill so that nobody is lost in pure black. It is a help for the eye, not a lamp. Keep it near the
player, and let it fade to nothing in the open places, so that a chasm is truly black. Orcs and trolls keep their sight in the dark.

**Order of brightness.** Your own light first, then the way on, then danger, then the far black. Nothing behind a room is ever lighter than the rock in front of it.

## Daylight

The user, 28 December: "if there is a windows, there is light (at day time)" ([0585](../adr/0585-in-moria-a-window-or-shaft-to-the-outside-gives-daylight-even-in-a-roo.md)). This section is the list behind that rule. The strengths are proposals.

**The books say the same.** Moria had great windows on the mountainside and shafts that brought light to the upper reaches. In the Twenty-first
Hall a pale gleam comes from a shaft near the roof. A wide shaft in the Chamber of Mazarbul shows a small patch of sky, and its light falls on the
tomb. The First Hall has high windows to the east and is bright by day. The passage behind Mazarbul has no shaft and is utterly dark.

| Strength by day | Rooms | What the words say |
|---|---|---|
| **Full**, marked lit | the Watchroom (37499), the Chamber of Mazarbul (37201), Hall of Lore and its pool (37246 to 37254), Small Dome (34273), Freezing Cave (37370), Look-out Post (37403) | open view, a shaft to the sky, airshafts with quartz that turns the light inward, a broken roof |
| **Full**, marked dark | Hall of the Eastern Gate (34061), First Hall (34062), Chamber of the Eastern Guard (34066), the Rising Hall (37464) | "flooded with daylight whenever the sun shines"; great shafts onto the mountainside; "bright sunlight"; the sky can be seen |
| **Soft**, marked dark | Durin's Tower (38004), a Wide Path (37293) | one window onto snow; shafts of light now and then from on high |
| **Faint**, marked dark, source unclear | Yavanna's Avenue (34429), On the Great Stairway (34356) | "some scant light from somewhere above"; a great ornamental window dimly seen to the west |

The ledge (37371) and the peak (38005) lie outdoors and have the open sky already.

*The two unclear rooms.* Yavanna's Avenue gets a weak grey patch on its carved faces. At the Great Stairway the window itself is pale by day and lights
nothing below, because the hall beneath it is "impenetrable blackness" in its own words. The user, 29 December: there is no
window above the Doors of Durin ([0590](../adr/0590-the-doors-of-durin-have-no-window-above-them.md)). Where this window stands is open, and it brings no daylight in over the gate.

**The sunny room.** The Watchroom is the only room inside the mountain where the map records that the sun kills trolls. It lies at the
southern end of the Southern Road, up a stair from the bats' chamber. The other two such places are the ledge and the peak. The gate hall, the guard's
chamber and the First Hall are bright too, but the map records them as safe for trolls. The Rising Hall has no record either way.

**Light in the next room.** Through an open way the neighbour gets a weak gleam near the opening, one room far. This fits the rest of the First Hall
(34063), the Antechamber (37463), the Icy Passage (37369), the foot of the stair below the Watchroom (37498) and the stair head beneath Durin's Tower
(38942). A shut door stops it, an open one lets it through. It never comes through a hidden way the player has not found.

**No daylight** from these windows and shafts: the guard rooms above the Gathering Halls (34457 to 34462) and 37202, whose windows look into the
halls; shop windows on a dark street (34354); a window sealed or destroyed (37240); the dark oculus of the Old Dome (37292); air shafts that are too long, too narrow or blocked
(37197, 37262, 37500, 37536, 37792, 37812, 37847, 41088 to 41094).

**By the hour.** The eastern rooms take direct sun in the morning only, then grey light until dusk. The western ones, the Freezing Cave and the great window,
glow late in the day. At night all of them are as black as the rest.

*Today* the game gives none of the rooms marked dark any daylight. Nothing here is built, and no picture was taken.

## Stone

The user, 29 December: "this square tile set used everywhere is NOT correct. Moria walls are hewn, polished and porcessed stone"
([0589](../adr/0589-moria-is-hewn-and-polished-stone-square-tiles-only-where-a-room-names.md)). Worked walls are the mountain itself, dressed and polished, without a tile grid or block courses. Tiles and slabs
appear where a room names them.

## Age over the good work

The user, 30 December, on the Gate and Crossroads pictures: "You have brand new halls, yellowish (is this correct?) and lights in the walls, working and
functional. But moria is abandoned orc inhabited place. Who does the lights? Who fixes the things? It should be dirty, dark, covered with dust and may be a
little cobwebs. (very little, dust is better) I mean figuratively, not extactly \"do this\"". And: "What you do right now is the brand new look, and it
looks great."

The words agree. Inside Durin's Gate (34357): "Sconces and lamps, unused now for centuries". Durin's Way (34284): grey granite and white marble, "the
lanterns, hanging from rings in the ceiling, are broken and useless". By a plain word search over the 1,247 Moria rooms, about 74 name dust and about a
dozen name cobwebs.

*How to do it is a proposal, not the user's order:*

- **The new look is what the dwarves built.** Keep its shapes and stone. Age goes over it as a second layer, so one hall can be cleaner or fouler than the next.
- **Nobody tends the lamps.** Dwarven lamps, niches and sconces are dark, some broken or gone. Light is what you carry, daylight, and fires where the words
  give someone who keeps them.
- **Dust first.** Grey and dull, thick in corners, on ledges and at pier feet, thin where feet pass. The polish shows only on the worn way.
- **Neglect.** Chips, fallen pieces, stains. Soot, bones and filth where orcs or trolls live, not everywhere.
- **Cobwebs almost never:** where the words name them, and a rare corner.
- **Colour.** The stone is grey, white and black. Yellow comes only from the flame you carry.

## Fog and air

Today one thin, nearly black haze covers everything underground. It is right for corridors and too thin for depth: at a distance of 100 units it hides
less than half.

| Layer | Where | Look |
|---|---|---|
| Depth dark | all open places | black that thickens downward and outward, not grey fog. Bridges on other levels sink into it one after another |
| Cold mist | the Dark Lake, wells, waterfalls, the river | low, thin, slow, lit only by what you carry |
| Warm haze | Durin's Chimney, lava halls | rises. Air shimmers over lava |
| Smoke | orc and troll halls, smithies | hangs under the roof, tinted by its fire |
| Dust | the fallen quarter, the mines, daylight shafts | single motes in a beam, a trickle from the roof now and then |
| Ash and embers | Halls of Fire, the Red Eye | few, drifting up |

- Mist never hides an exit, a person or a creature near the player.
- Mist stands where the words or the water give a reason. About 59 rooms speak of mist, or of air moving from below; that is a word count, not a reading.

**Sound carries half of the depth.** Long echo in the open places, short in passages. A low moan of wind in the Chimney. Water heard long before it is
seen, west of Roin's Scar. A pebble that falls and is not heard to land. Distant hammering, rarely. Silence at Durin's Bridge.

## Look by region

| Region | Stone | Light and air |
|---|---|---|
| West Gate, Dark Road | fine dwarven work, abandoned | dead lamps, still air, wells and cracks |
| Upper city, Hall of Lore | the finest, polished black and white | cold daylight from high shafts |
| Gathering Halls, East Gate | giant pillars | black, with daylight at the gate and in the First Hall |
| Mines and old caves | rough rock, supports, rubble | dust, no source at all |
| Troll and orc halls | dwarven walls, soot and filth | smoky fire |
| Royal Deeps | rich, defiled | red braziers, incense smoke |
| Halls of Fire | black, glassy | lava from below, embers |
| Water ways | wet, worn | mist, glints, noise |

## Cost limits

- The depth dark is part of the rock's shading, not true volumetric fog. It must work on the older renderer too.
- One lamp a room, lit only near the player, as today. Lava and the Chimney's glow count as one wide light each.
- Distant shapes are repeated simple pieces without shadows. Low settings draw fewer levels.
- Every trial is measured against the same view before it.

## Order of work

**Start with the [monumental junctions](moria-junctions.md)** under decision 0583. The western fork comes first, then Hwain’s Way and the Crossroads. The following trials follow that work. Each ends with pictures for the user before anything lands.

1. **Trial:** Durin's Bridge for the drop, and a stretch of the Endless Stair for the open shaft, both with the depth dark and the light rules.
2. **Light pass:** the missing fires, dead lamps, daylight shafts, darkness in the open places.
3. **Stair set:** broad, wall and broken stairs, first at Durin's Gate and the First Hall. Run and finish the broken stair at 37489.
4. **Walkways and bridges,** then Roin's Scar.
5. **Durin's Chimney** with the 8-room move and its tower.
6. **Repairs:** Mahal's Wells, the river, the bent links.

Walls by the December reading (FIX.1407) run beside this and change more of what one sees than any single step here.

## Taken over from closed Moria tickets, 31 December

On 31 December the session "Mapedit and map fixes" closed five Moria tickets and passed on the user's words: "CLose moria tickets, moria worker is
on moria now". None was finished. FEAT.889 replaces them, but it is about Durin's Gate, so the open work is listed here.

- **Dwarven hall or cavern, room by room (was FIX.1407).** All 1,247 rooms are read: 841 hall, 157 cavern, 129 cut rock, 119 dwarven works in the
  open cavern, 1 open air. File: knowledge repository, `readings/moria-hall-or-cavern-2026-12-24/final.jsonl`. Nothing draws by it yet. It is the input for
  replacing the old wall panels: it says which rooms get fitted walls, cut rock or natural rock. Left: settle the disputed rooms, read
  121 rooms it skipped (lava pools, Silver Lace Alley). The older branch fix/1407-refix-1224 is out of date.
- **The broken stair at 37489 (was FEAT.755).** The user: "yes, thought very curious, how it will work in the game with fights and patrols of mobs
  :)". Built on feat/moria-broken-stair-1224 @ a19f243606, never run in the game, far behind main. First step: new worktree, merge main, run it.
  Also open there: a study of large stairs that carry exits and rooms.
- **Walkway kit (was FEAT.671).** The user: "Moria shall have a lot of this, this should be a whole kit". Narrow walkways, crossings, platforms on
  columns, landings, broken ends; 90 rooms. Together with the bridges with a side way (FEAT.760, still open, also outside Moria).
- **Four layout rules (was FEAT.451).** A check that names rooms whose exits do not reach their neighbours; stairs span between two floors; a way up
  or down keeps both rooms in one column; one Durin's Chimney. To compare with the M2 layout before anything is built.
- **Dark bank before the wall at 116587 west (was FIX.1937).** Reviewed branch fix/1937-wall-cover-1227 @ 69c149908f, later held: a trial bake did not
  cure this side, and it buried the head of the stair at 34378. It changes 37 sides over the whole map, so it needs a bake.
- **Bridges at 37442 and 37568.** The deck runs up to a closed wall as if there were a way out. Not a ticket yet.

## Answered by the user

- **Daylight in rooms the game calls dark** (28 December): yes, by day, wherever there is a window or shaft to the outside. See [Daylight](#daylight).
- **The trial at Durin's Bridge and the Endless Stair** (28 December): it waits for the [junction plan](moria-junctions.md).
- **Moria looks abandoned, not new** (30 December): dark, dirty, dusty, hardly any cobwebs; meant as a direction, not a list. See [Age](#age-over-the-good-work).
